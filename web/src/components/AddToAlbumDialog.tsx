import { useQuery, useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { api, appUrls } from '../api/api'
import { errorMessage } from '../api/client'
import { useI18n } from '../i18n'
import type { AlbumFolderSource } from '../lib/folderActions'
import { useToast } from '../state/toast'
import { Dialog } from './Dialog'
import { ErrorState, Spinner } from './common'
import { Icon } from './Icon'

interface Props {
  mediaIds: number[]
  /** Folders to add as well; the dialog then asks whether to link them or copy their current photos. */
  folders?: AlbumFolderSource[]
  onClose: () => void
  onDone?: () => void
}

export type FolderMode = 'link' | 'snapshot'

/** Adds the folders to an existing album; returns the number of failures and the first error message. */
export async function addFoldersToAlbum(albumId: number, folders: AlbumFolderSource[], mode: FolderMode, recursive: boolean): Promise<{ added: number; linked: number; failed: number; reason: string }> {
  const out = { added: 0, linked: 0, failed: 0, reason: '' }
  if (mode === 'snapshot') {
    try {
      out.added = (await api.albumAddFolderItems(albumId, folders.map((f) => f.path), recursive)).added
    } catch (e) {
      out.failed = folders.length
      out.reason = errorMessage(e)
    }
    return out
  }
  for (const f of folders) {
    try {
      await api.albumLinkFolder(albumId, f.path, recursive)
      out.linked++
    } catch (e) {
      out.failed++
      out.reason ||= errorMessage(e)
    }
  }
  return out
}

/** Picks an existing album (own or shared with write access) or creates a new one, then adds the items. */
export function AddToAlbumDialog({ mediaIds, folders = [], onClose, onDone }: Props) {
  const { t, tn } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const [text, setText] = useState('')
  const [busy, setBusy] = useState(false)
  const [mode, setMode] = useState<FolderMode>('link')
  const [recursive, setRecursive] = useState(() => folders.some((f) => f.hasSubfolders))
  const hasFolders = folders.length > 0
  const q = useQuery({ queryKey: ['albums', 'all'], queryFn: () => api.albums('all') })
  // Most recently changed first: the album you are filling now is usually at the top.
  const writable = (q.data ?? []).filter((a) => a.permission === 'owner' || a.permission === 'write').sort((a, b) => b.updatedAt.localeCompare(a.updatedAt))
  const name = text.trim()
  const needle = name.toLowerCase()
  const shown = writable.filter((a) => a.name.toLowerCase().includes(needle))
  const exact = writable.some((a) => a.name.trim().toLowerCase() === needle)
  const canCreate = name !== '' && !exact

  const finish = async () => {
    await qc.invalidateQueries({ queryKey: ['albums'] })
    await qc.invalidateQueries({ queryKey: ['album'] })
    await qc.invalidateQueries({ queryKey: ['media'] })
    onDone?.()
    onClose()
  }
  const report = (added: number, fr: { linked: number; failed: number; reason: string }, albumName: string) => {
    if (fr.failed > 0) toast.error(t('albums.linkFailed', { n: fr.failed, reason: fr.reason }))
    else if (fr.linked > 0) toast.success(t('albums.linkedN', { n: fr.linked, name: albumName }))
    else toast.success(added > 0 ? t('albums.addedTo', { n: added, name: albumName }) : t('albums.alreadyIn', { name: albumName }))
  }
  const addTo = async (id: number, albumName: string) => {
    setBusy(true)
    try {
      let added = mediaIds.length > 0 ? (await api.albumAdd(id, mediaIds)).added : 0
      const fr = hasFolders ? await addFoldersToAlbum(id, folders, mode, recursive) : { added: 0, linked: 0, failed: 0, reason: '' }
      added += fr.added
      report(added, fr, albumName)
      await finish()
    } catch (e) {
      toast.error(errorMessage(e))
      setBusy(false)
    }
  }
  const create = async () => {
    const n = name
    if (!n) return
    setBusy(true)
    try {
      const alb = await api.createAlbum({ name: n, mediaIds })
      const fr = hasFolders ? await addFoldersToAlbum(alb.id, folders, mode, recursive) : { added: 0, linked: 0, failed: 0, reason: '' }
      if (fr.failed > 0) toast.error(t('albums.linkFailed', { n: fr.failed, reason: fr.reason }))
      else toast.success(t('albums.createdWith', { name: n }))
      await finish()
    } catch (err) {
      toast.error(errorMessage(err))
      setBusy(false)
    }
  }

  return (
    <Dialog open onClose={onClose} title={`${t('albums.addTo')} (${[mediaIds.length > 0 ? tn('items', mediaIds.length) : '', hasFolders ? tn('folders', folders.length) : ''].filter(Boolean).join(', ')})`}>
      {hasFolders && (
        <fieldset className="mode-pick">
          <legend className="subhead">{t('albums.modeTitle')}</legend>
          <label className="radio-row">
            <input type="radio" name="album-folder-mode" checked={mode === 'link'} onChange={() => setMode('link')} /> <Icon name="link" size={14} /> {t('albums.modeLink')}
          </label>
          <label className="radio-row">
            <input type="radio" name="album-folder-mode" checked={mode === 'snapshot'} onChange={() => setMode('snapshot')} /> {t('albums.modeSnapshot')}
          </label>
          <label className="radio-row indent">
            <input type="checkbox" checked={recursive} onChange={(e) => setRecursive(e.target.checked)} /> {t('albums.includeSub')}
          </label>
        </fieldset>
      )}
      <form
        className="album-find"
        onSubmit={(e) => {
          e.preventDefault()
          if (busy) return
          // Enter: the only match wins, otherwise create the typed name.
          if (shown.length === 1 && name) void addTo(shown[0].id, shown[0].name)
          else if (canCreate) void create()
        }}
      >
        <Icon name="search" size={16} />
        <input type="search" aria-label={t('albums.findOrCreate')} placeholder={t('albums.findOrCreate')} value={text} onChange={(e) => setText(e.target.value)} maxLength={120} />
      </form>
      {q.isLoading ? (
        <Spinner />
      ) : q.isError ? (
        <ErrorState error={q.error} onRetry={() => void q.refetch()} />
      ) : (
        <>
          {writable.length === 0 && !canCreate && <p className="muted">{t('albums.noWritable')}</p>}
          <ul className="list album-pick">
            {shown.map((a) => (
              <li key={a.id}>
                <button className="list-btn" disabled={busy} onClick={() => void addTo(a.id, a.name)}>
                  <span className="album-pick-cover">
                    {a.coverId ? <img src={appUrls.thumb({ id: a.coverId, thumbVersion: a.coverThumbVersion ?? '' }, 'sm')} alt="" loading="lazy" /> : <Icon name="timeline" size={20} />}
                  </span>
                  <span className="grow">
                    <strong>{a.name}</strong>
                    <br />
                    <span className="muted small-text">{tn('items', a.itemCount)}</span>
                  </span>
                  {a.permission === 'write' && <span className="badge">{t('albums.sharedBadge')}</span>}
                </button>
              </li>
            ))}
            {canCreate && (
              <li>
                <button className="list-btn" disabled={busy} onClick={() => void create()}>
                  <span className="album-pick-cover new"><Icon name="plus" size={20} /></span>
                  <span className="grow">
                    <strong>{t('albums.createNamed', { name })}</strong>
                  </span>
                </button>
              </li>
            )}
          </ul>
        </>
      )}
    </Dialog>
  )
}
