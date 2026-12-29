// Package media wraps exiftool, ImageMagick and ffmpeg for metadata, thumbnails,
// transcoding and edits, and defines the supported file formats.
package media

import (
	"slices"
	"sort"
	"strings"
)

// Categories.
const (
	CatImage = "image"
	CatRaw   = "raw"
	CatVideo = "video"
)

var imageExts = []string{"jpg", "jpeg", "png", "gif", "webp", "heic", "heif", "avif", "bmp", "tif", "tiff", "jxl"}
var rawExts = []string{"dng", "cr2", "cr3", "crw", "nef", "nrw", "arw", "srf", "sr2", "raf", "orf", "rw2", "pef", "srw", "x3f", "3fr", "erf", "kdc", "mrw", "rwl", "iiq"}
var videoExts = []string{"mp4", "m4v", "mov", "avi", "mkv", "webm", "3gp", "3g2", "mts", "m2ts", "ts", "wmv", "flv", "mpg", "mpeg", "vob", "ogv"}

var extCategory = map[string]string{}

func init() {
	for _, e := range imageExts {
		extCategory[e] = CatImage
	}
	for _, e := range rawExts {
		extCategory[e] = CatRaw
	}
	for _, e := range videoExts {
		extCategory[e] = CatVideo
	}
}

// Categories lists extensions per category in API order.
func Categories() []struct {
	Key        string
	Extensions []string
} {
	return []struct {
		Key        string
		Extensions []string
	}{{CatImage, imageExts}, {CatRaw, rawExts}, {CatVideo, videoExts}}
}

// AllExts returns every supported extension, sorted.
func AllExts() []string {
	out := make([]string, 0, len(extCategory))
	for e := range extCategory {
		out = append(out, e)
	}
	sort.Strings(out)
	return out
}

// ExtOf returns the lower-case extension without dot.
func ExtOf(name string) string {
	i := strings.LastIndexByte(name, '.')
	if i < 0 || i == len(name)-1 {
		return ""
	}
	return strings.ToLower(name[i+1:])
}

// StemOf returns the lower-case name without extension.
func StemOf(name string) string {
	i := strings.LastIndexByte(name, '.')
	if i <= 0 {
		return strings.ToLower(name)
	}
	return strings.ToLower(name[:i])
}

// Category returns the category of an extension, or "" if unsupported.
func Category(ext string) string { return extCategory[ext] }

// Supported reports whether the file name has a supported extension.
func Supported(name string) bool { return extCategory[ExtOf(name)] != "" }

// TypeOf maps a category to the API "type" (image or video).
func TypeOf(category string) string {
	if category == CatVideo {
		return "video"
	}
	return "image"
}

var mimes = map[string]string{
	"jpg": "image/jpeg", "jpeg": "image/jpeg", "png": "image/png", "gif": "image/gif", "webp": "image/webp",
	"heic": "image/heic", "heif": "image/heif", "avif": "image/avif", "bmp": "image/bmp", "tif": "image/tiff",
	"tiff": "image/tiff", "jxl": "image/jxl",
	"mp4": "video/mp4", "m4v": "video/mp4", "mov": "video/quicktime", "avi": "video/x-msvideo",
	"mkv": "video/x-matroska", "webm": "video/webm", "3gp": "video/3gpp", "3g2": "video/3gpp2",
	"mts": "video/mp2t", "m2ts": "video/mp2t", "ts": "video/mp2t", "wmv": "video/x-ms-wmv",
	"flv": "video/x-flv", "mpg": "video/mpeg", "mpeg": "video/mpeg", "vob": "video/mpeg", "ogv": "video/ogg",
	"dng": "image/x-adobe-dng", "cr2": "image/x-canon-cr2", "cr3": "image/x-canon-cr3", "nef": "image/x-nikon-nef",
	"arw": "image/x-sony-arw", "raf": "image/x-fuji-raf", "orf": "image/x-olympus-orf", "rw2": "image/x-panasonic-rw2",
}

// MimeOf returns the Content-Type for an extension.
func MimeOf(ext string) string {
	if m, ok := mimes[ext]; ok {
		return m
	}
	if extCategory[ext] == CatRaw {
		return "image/x-raw"
	}
	return "application/octet-stream"
}

// BrowserVideo reports whether a video can be played directly by browsers
// given container extension and codecs (as reported by ffprobe).
func BrowserVideo(ext, vcodec, acodec string) bool {
	vcodec, acodec = strings.ToLower(vcodec), strings.ToLower(acodec)
	switch ext {
	case "mp4", "m4v", "mov":
		if vcodec != "h264" {
			return false
		}
		return acodec == "" || acodec == "aac" || acodec == "mp3"
	case "webm":
		okv := vcodec == "vp8" || vcodec == "vp9" || vcodec == "av1"
		oka := acodec == "" || acodec == "opus" || acodec == "vorbis"
		return okv && oka
	}
	return false
}

// LargeVideo reports whether the converted copy of a video of this size is smaller than the
// original (the copy has at most 1080 pixels on the short side).
func LargeVideo(w, h int) bool { return min(w, h) > 1080 }

// DirectVideo reports whether a video that not every browser plays can be given to a client as it
// is, because the client says it decodes the codec itself (names as in ffprobe: hevc, vp9, av1).
func DirectVideo(ext, vcodec, acodec string, decodes []string) bool {
	vcodec = strings.ToLower(vcodec)
	if vcodec == "h265" {
		vcodec = "hevc"
	}
	return slices.Contains(decodes, vcodec) && CastVideo(ext, vcodec, acodec)
}

// CastVideo reports whether a video that browsers may not play is still worth sending to a TV
// as it is: Google TV devices decode HEVC (and VP9, AV1 on newer ones) in MP4/MOV themselves.
// The TV says when it cannot, and the client then asks for the converted copy.
func CastVideo(ext, vcodec, acodec string) bool {
	vcodec, acodec = strings.ToLower(vcodec), strings.ToLower(acodec)
	switch ext {
	case "mp4", "m4v", "mov":
	default:
		return false
	}
	switch vcodec {
	case "hevc", "h265", "vp9", "av1":
	default:
		return false
	}
	return acodec == "" || acodec == "aac" || acodec == "mp3"
}
