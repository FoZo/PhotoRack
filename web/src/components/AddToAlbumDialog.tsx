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
  const [filter, setFilter] = useState('')
  const [name, setName] = useState('')
  const [busy, setBusy] = useState(false)
  const [mode, setMode] = useState<FolderMode>('link')
  const [recursive, setRecursive] = useState(() => folders.some((f) => f.hasSubfolders))
  const hasFolders = folders.length > 0
  const q = useQuery({ queryKey: ['albums', 'all'], queryFn: () => api.albums('all') })
  const writable = (q.data ?? []).filter((a) => a.permission === 'owner' || a.permission === 'write')
  const shown = writable.filter((a) => a.name.toLowerCase().includes(filter.trim().toLowerCase()))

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
  const create = async (e: React.FormEvent) => {
    e.preventDefault()
    const n = name.trim()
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
      <form className="row" onSubmit={create}>
        <label className="field grow">
          <span>{t('albums.newNamed')}</span>
          <input value={name} onChange={(e) => setName(e.target.value)} placeholder={t('albums.newPlaceholder')} maxLength={120} />
        </label>
        <button className="btn primary self-end" disabled={busy || !name.trim()}>
          <Icon name="plus" size={16} /> {t('common.create')}
        </button>
      </form>
      <h3 className="subhead">{t('albums.chooseAlbum')}</h3>
      {q.isLoading ? (
        <Spinner />
      ) : q.isError ? (
        <ErrorState error={q.error} onRetry={() => void q.refetch()} />
      ) : writable.length === 0 ? (
        <p className="muted">{t('albums.noWritable')}</p>
      ) : (
        <>
          {writable.length > 6 && (
            <input type="search" aria-label={t('albums.search')} placeholder={t('albums.search')} value={filter} onChange={(e) => setFilter(e.target.value)} />
          )}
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
          </ul>
        </>
      )}
    </Dialog>
  )
}
