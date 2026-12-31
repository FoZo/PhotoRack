import { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState, type ReactNode } from 'react'
import { useNavigate } from 'react-router-dom'
import { api } from '../api/api'
import { errorMessage } from '../api/client'
import { AddToAlbumDialog } from '../components/AddToAlbumDialog'
import type { AlbumFolderSource } from '../lib/folderActions'
import { FolderPicker } from '../components/FolderPicker'
import { Icon } from '../components/Icon'
import type { MenuItem } from '../components/Menu'
import type { Folder, Media } from '../api/types'
import { useI18n } from '../i18n'
import { startDownload } from '../lib/clipboard'
import { countEntries } from '../lib/deleteText'
import type { DragItem } from '../lib/dropTargets'
import { canAlbumFolder, canFavoriteFolder, toAlbumSource } from '../lib/folderActions'
import { rightsOf } from '../lib/rights'
import { useDialogs } from './confirm'
import { useRefreshAll } from './refresh'
import { selection } from './selection'
import { useToast } from './toast'
import { useTransfer } from './transfer'

interface Api {
  /** Asks for confirmation (with folder/item counts) and moves the entries to the trash. */
  remove: (entries: DragItem[]) => Promise<boolean>
  /** Opens the destination picker and then moves or copies. */
  pick: (mode: 'move' | 'copy', entries: DragItem[]) => void
  download: (entries: DragItem[]) => Promise<void>
  /**
   * Right-click menu for a media tile or folder card. Acts on the whole selection when the target is
   * part of it, otherwise on the target alone. `extra` entries (single-item actions) come first.
   */
  menu: (e: React.MouseEvent, target: DragItem | null, extra?: MenuItem[]) => void
  showMenu: (e: { clientX: number; clientY: number; preventDefault: () => void }, items: MenuItem[]) => void
  /** Marks or unmarks folders as favorites (skips folders that cannot be favorites). */
  favoriteFolders: (folders: Folder[], on: boolean) => Promise<void>
  /** Opens the "add to album" dialog for media ids and/or folders. */
  addToAlbum: (mediaIds: number[], folders: Folder[]) => void
  /** Favorite and "add to album" entries of a folder's menu. */
  folderItems: (f: Folder) => MenuItem[]
}

const Ctx = createContext<Api | null>(null)

interface MenuState {
  x: number
  y: number
  items: MenuItem[]
}

/** Shared copy/move/delete actions for media and folders, plus the context menu that exposes them. */
export function ItemActionsProvider({ children }: { children: ReactNode }) {
  const { t, tn } = useI18n()
  const toast = useToast()
  const navigate = useNavigate()
  const { confirm } = useDialogs()
  const refresh = useRefreshAll()
  const transfer = useTransfer()
  const [picking, setPicking] = useState<{ mode: 'move' | 'copy'; entries: DragItem[] } | null>(null)
  const [menu, setMenu] = useState<MenuState | null>(null)
  const [albumTarget, setAlbumTarget] = useState<{ mediaIds: number[]; folders: AlbumFolderSource[] } | null>(null)

  const favoriteFolders = useCallback<Api['favoriteFolders']>(
    async (folders, on) => {
      const targets = folders.filter(canFavoriteFolder)
      if (targets.length === 0) return
      try {
        await Promise.all(targets.map((f) => api.setFolderFavorite(f.path, on)))
        toast.success(targets.length === 1 ? t(on ? 'favorites.folderFavorited' : 'favorites.folderUnfavorited') : t(on ? 'favorites.foldersFavorited' : 'favorites.foldersUnfavorited', { n: targets.length }))
        await refresh()
      } catch (e) {
        toast.error(errorMessage(e))
      }
    },
    [refresh, t, toast],
  )
  const addToAlbum = useCallback<Api['addToAlbum']>((mediaIds, folders) => {
    const fs = folders.filter(canAlbumFolder).map(toAlbumSource)
    if (mediaIds.length === 0 && fs.length === 0) return
    setAlbumTarget({ mediaIds, folders: fs })
  }, [])
  const resetCover = useCallback(
    async (f: Folder) => {
      try {
        await api.clearFolderCover(f.path)
        toast.success(t('cover.resetDone', { name: f.name }))
        await refresh()
      } catch (e) {
        toast.error(errorMessage(e))
      }
    },
    [refresh, t, toast],
  )
  const folderItems = useCallback<Api['folderItems']>(
    (f) => [
      { label: f.favorite ? t('favorites.folderRemove') : t('favorites.folderAdd'), icon: 'heart', onClick: () => void favoriteFolders([f], !f.favorite), hidden: !canFavoriteFolder(f) },
      { label: t('albums.addTo'), icon: 'plus', onClick: () => addToAlbum([], [f]), hidden: !canAlbumFolder(f) },
      { label: t('cover.reset'), icon: 'refresh', onClick: () => void resetCover(f), hidden: !f.coverCustom || !rightsOf(f).edit || !!f.vault },
    ],
    [addToAlbum, favoriteFolders, resetCover, t],
  )

  const remove = useCallback(
    async (entries: DragItem[]) => {
      const deletable = entries.filter((e) => e.canDelete)
      if (deletable.length === 0) return false
      const { folders, files } = countEntries(deletable)
      let message: string
      if (deletable.length === 1 && folders === 1) message = t('folders.deleteMsg', { name: deletable[0].name })
      else if (folders === 0) message = t('bulk.deleteMsg', { n: files })
      else {
        const what = files === 0 ? tn('folders', folders) : t('del.and', { a: tn('folders', folders), b: tn('items', files) })
        message = t('del.msg', { what })
      }
      const ok = await confirm({ title: folders > 0 ? t('del.titleFolders') : t('bulk.deleteTitle'), message, confirmLabel: t('common.delete'), danger: true })
      if (!ok) return false
      try {
        await api.remove(deletable.map((e) => e.path))
        toast.success(t('bulk.deleted'), { label: t('nav.trash'), onClick: () => navigate('/trash') })
        selection.clear()
        await refresh()
        return true
      } catch (e) {
        toast.error(errorMessage(e))
        return false
      }
    },
    [confirm, navigate, refresh, t, tn, toast],
  )

  const download = useCallback(
    async (entries: DragItem[]) => {
      try {
        if (entries.length === 1 && !entries[0].isDir && entries[0].mediaId !== undefined) startDownload(`/api/v1/media/${entries[0].mediaId}/original?download=1`)
        else {
          toast.info(t('folders.zipStarted'))
          startDownload((await api.download(entries.map((e) => e.path))).url)
        }
      } catch (e) {
        toast.error(errorMessage(e))
      }
    },
    [t, toast],
  )

  const favoriteSelection = useCallback(
    async (media: Media[], folders: Folder[], on: boolean) => {
      try {
        await Promise.all([
          ...media.filter((m) => !!m.favorite !== on).map((m) => api.setFavorite(m.id, on)),
          ...folders.filter((f) => !!f.favorite !== on).map((f) => api.setFolderFavorite(f.path, on)),
        ])
        toast.success(t(on ? 'bulk.favorited' : 'bulk.unfavorited'))
        selection.clear()
        await refresh()
      } catch (e) {
        toast.error(errorMessage(e))
      }
    },
    [refresh, t, toast],
  )

  const showMenu = useCallback<Api['showMenu']>((e, items) => {
    if (items.every((i) => i.hidden)) return
    e.preventDefault()
    setMenu({ x: e.clientX, y: e.clientY, items })
  }, [])

  const ctxMenu = useCallback<Api['menu']>(
    (e, target, extra = []) => {
      const inSel = target && (selection.hasFolder(target.path) || selection.items.some((m) => m.path === target.path))
      const entries = inSel ? selection.dragItems() : target ? [target] : []
      if (entries.length === 0) return
      const many = entries.length > 1
      const selMedia = inSel ? selection.items : []
      const selFolders = inSel ? selection.folders : []
      const favTargets = selFolders.filter(canFavoriteFolder)
      const allFav = favTargets.every((f) => f.favorite) && selMedia.every((m) => m.favorite)
      const albumFolders = selFolders.filter(canAlbumFolder)
      const items: MenuItem[] = [
        ...(many ? [] : extra),
        ...(many
          ? [
              {
                label: allFav ? t('favorites.unfavoriteN', { n: selMedia.length + favTargets.length }) : t('favorites.favoriteN', { n: selMedia.length + favTargets.length }),
                icon: 'heart' as const,
                onClick: () => void favoriteSelection(selMedia, favTargets, !allFav),
                hidden: selMedia.length + favTargets.length === 0,
              },
              {
                label: t('favorites.addToAlbumN', { n: selMedia.length + albumFolders.length }),
                icon: 'plus' as const,
                onClick: () => addToAlbum(selMedia.map((m) => m.id), albumFolders),
                hidden: selMedia.length + albumFolders.length === 0,
              },
            ]
          : []),
        { label: many ? t('ctx.downloadN', { n: entries.length }) : t('common.download'), icon: 'download', onClick: () => void download(entries), hidden: !entries.every((x) => x.canRead) },
        { label: many ? t('ctx.moveN', { n: entries.length }) : t('folders.moveTo'), icon: 'move', onClick: () => setPicking({ mode: 'move', entries }), hidden: !entries.every((x) => x.canMove) },
        { label: many ? t('ctx.copyN', { n: entries.length }) : t('folders.copyTo'), icon: 'copy', onClick: () => setPicking({ mode: 'copy', entries }), hidden: !entries.every((x) => x.canRead) },
        { label: many ? t('ctx.deleteN', { n: entries.length }) : t('common.delete'), icon: 'trash', danger: true, onClick: () => void remove(entries), hidden: !entries.every((x) => x.canDelete) },
      ]
      showMenu(e, items)
    },
    [addToAlbum, download, favoriteSelection, remove, showMenu, t],
  )

  const value = useMemo<Api>(
    () => ({ remove, pick: (mode, entries) => setPicking({ mode, entries }), download, menu: ctxMenu, showMenu, favoriteFolders, addToAlbum, folderItems }),
    [remove, download, ctxMenu, showMenu, favoriteFolders, addToAlbum, folderItems],
  )

  return (
    <Ctx.Provider value={value}>
      {children}
      {albumTarget && <AddToAlbumDialog mediaIds={albumTarget.mediaIds} folders={albumTarget.folders} onClose={() => setAlbumTarget(null)} onDone={() => selection.clear()} />}
      {menu && <ContextMenu {...menu} onClose={() => setMenu(null)} />}
      {picking && (
        <FolderPicker
          title={picking.mode === 'move' ? t('bulk.moveTo') : t('bulk.copyTo')}
          confirmLabel={picking.mode === 'move' ? t('common.move') : t('common.copy')}
          exclude={picking.entries.filter((i) => i.isDir).map((i) => i.path)}
          vaults
          onClose={() => setPicking(null)}
          onPick={(dest) => {
            const p = picking
            setPicking(null)
            void transfer(p.mode, p.entries, dest).then((done) => {
              if (done > 0) selection.clear()
            })
          }}
        />
      )}
    </Ctx.Provider>
  )
}

/** Floating menu at the pointer; closes on Esc, outside click, scroll or resize; arrow keys move focus. */
function ContextMenu({ x, y, items, onClose }: MenuState & { onClose: () => void }) {
  const { t } = useI18n()
  const ref = useRef<HTMLUListElement>(null)
  const visible = items.filter((i) => !i.hidden)
  const [pos, setPos] = useState({ left: x, top: y })
  useEffect(() => {
    const el = ref.current
    if (!el) return
    const r = el.getBoundingClientRect()
    setPos({ left: Math.max(4, Math.min(x, window.innerWidth - r.width - 4)), top: Math.max(4, Math.min(y, window.innerHeight - r.height - 4)) })
    el.querySelector<HTMLElement>('button')?.focus()
  }, [x, y])
  useEffect(() => {
    const down = (e: MouseEvent) => {
      if (!ref.current?.contains(e.target as Node)) onClose()
    }
    const key = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        e.preventDefault()
        onClose()
      } else if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
        e.preventDefault()
        const btns = [...(ref.current?.querySelectorAll<HTMLElement>('button') ?? [])]
        const i = btns.indexOf(document.activeElement as HTMLElement)
        btns[(i + (e.key === 'ArrowDown' ? 1 : -1) + btns.length) % btns.length]?.focus()
      }
    }
    document.addEventListener('mousedown', down)
    document.addEventListener('keydown', key)
    window.addEventListener('scroll', onClose, true)
    window.addEventListener('resize', onClose)
    window.addEventListener('blur', onClose)
    return () => {
      document.removeEventListener('mousedown', down)
      document.removeEventListener('keydown', key)
      window.removeEventListener('scroll', onClose, true)
      window.removeEventListener('resize', onClose)
      window.removeEventListener('blur', onClose)
    }
  }, [onClose])
  return (
    <ul ref={ref} className="menu-list ctx-menu" role="menu" aria-label={t('common.more')} style={{ position: 'fixed', left: pos.left, top: pos.top, right: 'auto' }} onContextMenu={(e) => e.preventDefault()}>
      {visible.map((i) => (
        <li key={i.label} role="none">
          <button
            role="menuitem"
            className={i.danger ? 'danger' : ''}
            onClick={() => {
              onClose()
              i.onClick()
            }}
          >
            {i.icon && <Icon name={i.icon} size={16} />} {i.label}
          </button>
        </li>
      ))}
    </ul>
  )
}

export function useItemActions(): Api {
  const v = useContext(Ctx)
  if (!v) throw new Error('ItemActionsProvider missing')
  return v
}

/** Same as useItemActions but null outside the provider (public pages). */
export function useItemActionsOptional(): Api | null {
  return useContext(Ctx)
}
