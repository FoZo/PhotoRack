import { useQuery } from '@tanstack/react-query'
import { useState } from 'react'
import { api, type MediaUrls } from '../api/api'
import { errorMessage } from '../api/client'
import type { Media } from '../api/types'
import { useI18n } from '../i18n'
import { useToast } from '../state/toast'
import { Dialog } from './Dialog'
import { Icon } from './Icon'
import { ErrorState, Spinner } from './common'

interface Props {
  media: Media
  urls: MediaUrls
  onClose: () => void
  onDone: () => void
}

/**
 * Picks the folder on the photo's branch (from its own folder up to the root of its space) whose
 * cover the photo becomes. Only folders the caller may edit are offered.
 */
export function FolderCoverDialog({ media, urls, onClose, onDone }: Props) {
  const { t } = useI18n()
  const toast = useToast()
  const [busy, setBusy] = useState(false)
  const q = useQuery({ queryKey: ['coverFolders', media.id, media.thumbVersion], queryFn: () => api.mediaCoverFolders(media.id), gcTime: 0 })
  // The server lists the nearest folder first; show the branch from the top down.
  const branch = [...(q.data?.folders ?? [])].reverse()

  const pick = async (path: string, name: string) => {
    setBusy(true)
    try {
      await api.setFolderCover(path, media.id)
      toast.success(t('cover.set', { name }))
      onDone()
    } catch (e) {
      toast.error(errorMessage(e))
      setBusy(false)
    }
  }

  return (
    <Dialog open onClose={onClose} title={t('cover.title')}>
      <div className="cover-pick-head">
        <img src={urls.thumb(media, 'sm')} alt="" width={56} height={56} />
        <p className="muted small-text">{t('cover.hint')}</p>
      </div>
      <div className="picker-list">
        {q.isLoading ? (
          <Spinner />
        ) : q.isError ? (
          <ErrorState error={q.error} onRetry={() => void q.refetch()} />
        ) : branch.length === 0 ? (
          <p className="muted pad">{t('cover.none')}</p>
        ) : (
          <ul className="list">
            {branch.map((f, i) => (
              <li key={f.path}>
                <button
                  className="list-btn"
                  style={{ paddingLeft: 12 + i * 16 }}
                  disabled={busy || f.isCover}
                  onClick={() => void pick(f.path, f.name)}
                  title={f.path}
                >
                  <Icon name="folder" size={18} /> <span className="grow">{f.name}</span>
                  {f.isCover && <span className="badge">{t('cover.current')}</span>}
                </button>
              </li>
            ))}
          </ul>
        )}
      </div>
    </Dialog>
  )
}
