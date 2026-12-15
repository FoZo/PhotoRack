//go:build linux

package dedupe

import (
	"encoding/binary"
	"errors"
	"os"
	"syscall"
	"unsafe"

	"golang.org/x/sys/unix"
)

func devOf(path string) uint64 {
	var st unix.Stat_t
	if unix.Stat(path, &st) != nil {
		return 0
	}
	return uint64(st.Dev)
}

// cloneFile creates dst as a reflink of src (FICLONE).
func cloneFile(src, dst string) error {
	in, err := os.Open(src)
	if err != nil {
		return err
	}
	defer in.Close()
	out, err := os.OpenFile(dst, os.O_WRONLY|os.O_CREATE|os.O_EXCL, 0o644)
	if err != nil {
		return err
	}
	cerr := unix.IoctlFileClone(int(out.Fd()), int(in.Fd()))
	out.Close()
	if cerr != nil {
		os.Remove(dst)
		return cerr
	}
	return nil
}

// maxDedupe is the largest range one FIDEDUPERANGE call takes on btrfs.
const maxDedupe = 16 << 20

// dedupeRange shares the blocks of dup with orig (FIDEDUPERANGE). The kernel locks both files
// and compares the bytes, so a file that changed in between is never touched.
func dedupeRange(orig, dup string) (int64, error) {
	in, err := os.Open(orig)
	if err != nil {
		return 0, err
	}
	defer in.Close()
	out, err := os.OpenFile(dup, os.O_RDWR, 0)
	if err != nil {
		return 0, err
	}
	defer out.Close()
	si, _ := in.Stat()
	so, _ := out.Stat()
	if si == nil || so == nil || si.Size() != so.Size() {
		return 0, errDiffers
	}
	size := si.Size()
	var done int64
	for off := int64(0); off < size; {
		n := min(int64(maxDedupe), size-off)
		r := unix.FileDedupeRange{
			Src_offset: uint64(off),
			Src_length: uint64(n),
			Info:       []unix.FileDedupeRangeInfo{{Dest_fd: int64(out.Fd()), Dest_offset: uint64(off)}},
		}
		if err := unix.IoctlFileDedupeRange(int(in.Fd()), &r); err != nil {
			return done, err
		}
		inf := r.Info[0]
		switch {
		case inf.Status == unix.FILE_DEDUPE_RANGE_DIFFERS:
			return done, errDiffers
		case inf.Status < 0:
			return done, syscall.Errno(-inf.Status)
		}
		if inf.Bytes_deduped == 0 {
			return done, errors.New("dedupe made no progress")
		}
		off += int64(inf.Bytes_deduped)
		done += int64(inf.Bytes_deduped)
	}
	return done, nil
}

// unsupported reports errors that mean "this filesystem (pair) cannot do it".
func unsupported(err error) bool {
	for _, e := range []error{unix.EOPNOTSUPP, unix.ENOTSUP, unix.EXDEV, unix.EINVAL, unix.ENOTTY, unix.EPERM, unix.ENOSYS, unix.EMLINK} {
		if errors.Is(err, e) {
			return true
		}
	}
	return false
}

var fsNames = map[int64]string{
	0x9123683E: "btrfs", 0x58465342: "xfs", 0xEF53: "ext4", 0x2FC12FC1: "zfs", 0xCA451A4E: "bcachefs",
	0x6969: "nfs", 0xFF534D42: "cifs", 0xFE534D42: "smb2", 0x794C7630: "overlayfs", 0x01021994: "tmpfs",
	0x65735546: "fuse", 0x4D44: "vfat", 0x2011BAB0: "exfat", 0x5346544E: "ntfs", 0x7366746E: "ntfs3", 0xF2F52010: "f2fs",
}

func fsName(path string) string {
	var st unix.Statfs_t
	if unix.Statfs(path, &st) != nil {
		return ""
	}
	if n, ok := fsNames[int64(st.Type)]; ok {
		return n
	}
	return "unknown"
}

// fsIocFiemap is FS_IOC_FIEMAP.
const fsIocFiemap = 0xC020660B

// firstExtent returns the physical address of the first extent of path (0 = unknown, inline
// or a hole).
func firstExtent(path string) uint64 {
	f, err := os.Open(path)
	if err != nil {
		return 0
	}
	defer f.Close()
	// struct fiemap (32 bytes) followed by one struct fiemap_extent (56 bytes).
	buf := make([]byte, 32+56)
	binary.NativeEndian.PutUint64(buf[8:], ^uint64(0)) // fm_length: everything
	binary.NativeEndian.PutUint32(buf[24:], 1)         // fm_extent_count
	if _, _, e := syscall.Syscall(syscall.SYS_IOCTL, f.Fd(), fsIocFiemap, uintptr(unsafe.Pointer(&buf[0]))); e != 0 {
		return 0
	}
	if binary.NativeEndian.Uint32(buf[20:]) == 0 { // fm_mapped_extents
		return 0
	}
	const inline = 0x200 // FIEMAP_EXTENT_DATA_INLINE
	if binary.NativeEndian.Uint32(buf[32+40:])&inline != 0 {
		return 0
	}
	return binary.NativeEndian.Uint64(buf[32+8:]) // fe_physical
}

// sharesBlocks reports whether a and b already start on the same blocks on disk.
func sharesBlocks(a, b string) bool {
	pa := firstExtent(a)
	return pa != 0 && pa == firstExtent(b)
}
