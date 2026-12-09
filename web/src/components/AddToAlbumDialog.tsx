import { useQuery, useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { api, appUrls } from '../api/api'
import { errorMessage } from '../api/client'
import { useI18n } from '../i18n'
import { useToast } from '../state/toast'
import { Dialog } from './Dialog'
import { ErrorState, Spinner } from './common'
import { Icon } from './Icon'

interface Props {
  mediaIds: number[]
  onClose: () => void
  onDone?: () => void
}

/** Picks an existing album (own or shared with write access) or creates a new one, then adds the items. */
export function AddToAlbumDialog({ mediaIds, onClose, onDone }: Props) {
  const { t, tn } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const [filter, setFilter] = useState('')
  const [name, setName] = useState('')
  const [busy, setBusy] = useState(false)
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
  const addTo = async (id: number, albumName: string) => {
    setBusy(true)
    try {
      const r = await api.albumAdd(id, mediaIds)
      toast.success(r.added > 0 ? t('albums.addedTo', { n: r.added, name: albumName }) : t('albums.alreadyIn', { name: albumName }))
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
      await api.createAlbum({ name: n, mediaIds })
      toast.success(t('albums.createdWith', { name: n }))
      await finish()
    } catch (err) {
      toast.error(errorMessage(err))
      setBusy(false)
    }
  }

  return (
    <Dialog open onClose={onClose} title={`${t('albums.addTo')} (${tn('items', mediaIds.length)})`}>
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
