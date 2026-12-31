import { useEffect, useRef, useState } from 'react'
import { api } from '../api/api'
import { errorMessage } from '../api/client'
import { useI18n } from '../i18n'
import { startDownload } from '../lib/clipboard'
import { toLocalInput } from '../lib/format'
import { actionsFor, rightsOf } from '../lib/rights'
import { useDialogs } from '../state/confirm'
import { canAlbumFolder, canFavoriteFolder, toAlbumSource } from '../lib/folderActions'
import { useItemActions } from '../state/itemActions'
import { useVaults } from '../state/vaults'
import { VaultSelectionBar } from './VaultSelectionBar'
import { useRefreshAll } from '../state/refresh'
import { useSelection } from '../state/selection'
import { useToast } from '../state/toast'
import { useTransfer } from '../state/transfer'
import { AddToAlbumDialog } from './AddToAlbumDialog'
import { Dialog } from './Dialog'
import { FolderPicker } from './FolderPicker'
import { Icon } from './Icon'

export function SelectionBar() {
  const { t, tn } = useI18n()
  const sel = useSelection()
  const toast = useToast()
  const { confirm } = useDialogs()
  const refresh = useRefreshAll()
  const [picker, setPicker] = useState<'move' | 'copy' | null>(null)
  const [albumOpen, setAlbumOpen] = useState(false)
  const [dateOpen, setDateOpen] = useState(false)
  const [dateVal, setDateVal] = useState('')
  const [busy, setBusy] = useState(false)
  const doTransfer = useTransfer()
  const actions = useItemActions()
  const vaults = useVaults()
  const vault = sel.vault ? vaults.vaults.find((v) => v.id === sel.vault!.id) : undefined

  // Delete key removes the selection (after confirmation); never while typing or inside dialogs/viewer
  const deleteRef = useRef<() => void>(() => undefined)
  useEffect(() => {
    const h = (e: KeyboardEvent) => {
      if (e.key !== 'Delete' || e.ctrlKey || e.metaKey || e.altKey || sel.count === 0 || e.defaultPrevented) return
      const el = e.target as HTMLElement | null
      if (el?.tagName === 'INPUT' || el?.tagName === 'TEXTAREA' || el?.tagName === 'SELECT' || el?.isContentEditable) return
      if (document.querySelector('.lightbox, dialog[open]')) return
      e.preventDefault()
      deleteRef.current()
    }
    window.addEventListener('keydown', h)
    return () => window.removeEventListener('keydown', h)
  }, [sel.count])
  if (sel.count === 0) return null
  if (sel.vault) {
    // the vault bar handles its own Delete key
    deleteRef.current = () => undefined
    return vault ? <VaultSelectionBar vault={vault} /> : null
  }

  const items = sel.items
  // media and folders are handled together by move, copy, download and delete; the rest is media only
  const entries = sel.api.dragItems()
  const paths = entries.map((e) => e.path)
  const hasPaths = entries.length === sel.count
  const mediaOnly = sel.folders.length === 0
  const can = {
    move: hasPaths && entries.every((e) => e.canMove),
    copy: hasPaths && entries.every((e) => e.canRead),
    date: mediaOnly && items.every((m) => actionsFor(rightsOf(m)).changeDate),
    remove: hasPaths && entries.every((e) => e.canDelete),
  }
  const albumCtx = sel.context
  const favFolders = sel.folders.filter(canFavoriteFolder)
  const albumFolders = sel.folders.filter(canAlbumFolder)
  const canFav = items.length + favFolders.length > 0
  const allFav = canFav && items.every((m) => m.favorite) && favFolders.every((f) => f.favorite)

  const guard = async (fn: () => Promise<void>) => {
    setBusy(true)
    try {
      await fn()
    } catch (e) {
      toast.error(errorMessage(e))
    } finally {
      setBusy(false)
    }
  }

  const download = () =>
    guard(async () => {
      if (items.length === 1 && mediaOnly) startDownload(`/api/v1/media/${items[0].id}/original?download=1`)
      else startDownload((await api.download(paths)).url)
    })

  const transfer = (mode: 'move' | 'copy', dest: string) =>
    guard(async () => {
      const done = await doTransfer(mode, entries, dest)
      if (done > 0) sel.api.clear()
      setPicker(null)
    })

  const remove = async () => {
    await guard(async () => {
      await actions.remove(entries)
    })
  }
  deleteRef.current = () => {
    if (can.remove) void remove()
    else toast.error(t('dnd.deleteDenied'))
  }

  const removeFromAlbum = async () => {
    if (!albumCtx) return
    const ok = await confirm({ title: t('albums.removeTitle'), message: t('albums.removeMsg', { n: items.length }), confirmLabel: t('albums.removeFrom'), danger: true })
    if (!ok) return
    await guard(async () => {
      await api.albumRemove(albumCtx.albumId, items.map((m) => m.id))
      toast.success(t('albums.removed'))
      sel.api.clear()
      await refresh()
    })
  }

  const favorite = () =>
    guard(async () => {
      await Promise.all([
        ...items.filter((m) => !!m.favorite === allFav).map((m) => api.setFavorite(m.id, !allFav)),
        ...favFolders.filter((f) => !!f.favorite === allFav).map((f) => api.setFolderFavorite(f.path, !allFav)),
      ])
      toast.success(allFav ? t('bulk.unfavorited') : t('bulk.favorited'))
      sel.api.clear()
      await refresh()
    })

  const saveDate = () =>
    guard(async () => {
      const d = new Date(dateVal)
      if (isNaN(d.getTime())) return
      const iso = d.toISOString()
      let failed = 0
      const queue = [...items]
      const worker = async () => {
        for (let m = queue.shift(); m; m = queue.shift()) {
          try {
            await api.patchMedia(m.id, iso)
          } catch {
            failed++
          }
        }
      }
      await Promise.all([worker(), worker(), worker()])
      if (failed) toast.error(t('bulk.dateFailed', { n: failed }))
      else toast.success(t('bulk.dateChanged'))
      setDateOpen(false)
      sel.api.clear()
      await refresh()
    })

  return (
    <div className="selection-bar" role="toolbar" aria-label={t('bulk.title')}>
      <button className="icon-btn" onClick={() => sel.api.clear()} aria-label={t('bulk.clear')} title={t('bulk.clear')}>
        <Icon name="close" />
      </button>
      <strong className="sel-count">{tn('selected', sel.count)}</strong>
      <button className="btn small ghost sel-all" onClick={() => sel.api.selectAllLoaded()}>{t('bulk.selectAll')}</button>
      <span className="grow" />
      {canFav && (
      <button className="icon-btn" disabled={busy} onClick={() => void favorite()} aria-label={allFav ? t('bulk.unfavorite') : t('bulk.favorite')} title={allFav ? t('bulk.unfavorite') : t('bulk.favorite')}>
        <Icon name="heart" filled={allFav} />
      </button>
      )}
      <button className="icon-btn" disabled={busy} onClick={() => void download()} aria-label={t('common.download')} title={t('common.download')}>
        <Icon name="download" />
      </button>
      {(items.length > 0 || albumFolders.length > 0) && (
      <button className="icon-btn" disabled={busy} onClick={() => setAlbumOpen(true)} aria-label={t('albums.addTo')} title={t('albums.addTo')}>
        <Icon name="plus" />
      </button>
      )}
      {mediaOnly && albumCtx?.canWrite && (
        <button className="icon-btn" disabled={busy} onClick={() => void removeFromAlbum()} aria-label={t('albums.removeFrom')} title={t('albums.removeFrom')}>
          <Icon name="close" />
        </button>
      )}
      {can.move && (
        <button className="icon-btn" disabled={busy} onClick={() => setPicker('move')} aria-label={t('folders.moveTo')} title={t('folders.moveTo')}>
          <Icon name="move" />
        </button>
      )}
      {can.copy && (
        <button className="icon-btn" disabled={busy} onClick={() => setPicker('copy')} aria-label={t('folders.copyTo')} title={t('folders.copyTo')}>
          <Icon name="copy" />
        </button>
      )}
      {can.date && (
        <button
          className="icon-btn"
          disabled={busy}
          onClick={() => {
            setDateVal(toLocalInput(items[0].takenAt))
            setDateOpen(true)
          }}
          aria-label={t('bulk.editDate')}
          title={t('bulk.editDate')}
        >
          <Icon name="calendar" />
        </button>
      )}
      {can.remove && (
        <button className="icon-btn danger" disabled={busy} onClick={() => void remove()} aria-label={t('common.delete')} title={t('common.delete')}>
          <Icon name="trash" />
        </button>
      )}
      {albumOpen && <AddToAlbumDialog mediaIds={items.map((m) => m.id)} folders={albumFolders.map(toAlbumSource)} onClose={() => setAlbumOpen(false)} onDone={() => sel.api.clear()} />}
      {picker && (
        <FolderPicker
          title={picker === 'move' ? t('bulk.moveTo') : t('bulk.copyTo')}
          confirmLabel={picker === 'move' ? t('common.move') : t('common.copy')}
          onClose={() => setPicker(null)}
          vaults
          onPick={(dest) => void transfer(picker, dest)}
        />
      )}
      <Dialog
        open={dateOpen}
        onClose={() => setDateOpen(false)}
        title={t('bulk.editDate')}
        footer={
          <>
            <button className="btn" onClick={() => setDateOpen(false)}>{t('common.cancel')}</button>
            <button className="btn primary" disabled={busy || !dateVal} onClick={() => void saveDate()}>{t('common.save')}</button>
          </>
        }
      >
        <p className="muted">{t('bulk.editDateHint', { n: items.length })}</p>
        <label className="field">
          <span>{t('info.taken')}</span>
          <input type="datetime-local" value={dateVal} onChange={(e) => setDateVal(e.target.value)} />
        </label>
      </Dialog>
    </div>
  )
}
