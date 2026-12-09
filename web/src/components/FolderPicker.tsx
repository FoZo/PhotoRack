import { useQuery, useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { api } from '../api/api'
import { errorMessage } from '../api/client'
import { useI18n } from '../i18n'
import { joinPath } from '../lib/format'
import { rightsOf } from '../lib/rights'
import { useDialogs } from '../state/confirm'
import { useToast } from '../state/toast'
import { Dialog } from './Dialog'
import { ErrorState, Spinner } from './common'
import { Icon } from './Icon'

interface Props {
  title: string
  confirmLabel: string
  initialPath?: string
  /** Paths that must not be chosen as destination (e.g. folders being moved). */
  exclude?: string[]
  onPick: (path: string) => void
  onClose: () => void
}

/** Folder browser dialog based on /browse; can create folders. */
export function FolderPicker({ title, confirmLabel, initialPath = '/', exclude = [], onPick, onClose }: Props) {
  const { t } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const { prompt } = useDialogs()
  const [path, setPath] = useState(initialPath)
  const q = useQuery({ queryKey: ['browse', 'picker', path], queryFn: () => api.browse({ path, limit: 1 }) })
  // vault roots cannot be a destination (content goes in through import), so they are not offered
  const d = q.data ? { ...q.data, folders: q.data.folders.filter((f) => !f.vault) } : undefined
  const writable = !!d && rightsOf(d).create && path !== '/' && path !== '/with-me'
  const excluded = exclude.some((e) => path === e || path.startsWith(`${e}/`))

  const create = async () => {
    const name = await prompt({ title: t('folders.newFolder'), label: t('common.name'), confirmLabel: t('common.create') })
    if (!name) return
    try {
      await api.mkdir(joinPath(path, name))
      void qc.invalidateQueries({ queryKey: ['browse'] })
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }

  return (
    <Dialog
      open
      onClose={onClose}
      title={title}
      footer={
        <>
          <button className="btn" onClick={create} disabled={!writable}>
            <Icon name="folderPlus" size={16} /> {t('folders.newFolder')}
          </button>
          <span className="grow" />
          <button className="btn" onClick={onClose}>
            {t('common.cancel')}
          </button>
          <button className="btn primary" disabled={!writable || excluded} onClick={() => onPick(path)}>
            {confirmLabel}
          </button>
        </>
      }
    >
      <nav className="crumbs" aria-label={t('folders.breadcrumbs')}>
        <button className="crumb" onClick={() => setPath('/')}>
          {t('nav.folders')}
        </button>
        {(d?.breadcrumbs ?? []).map((b) => (
          <span key={b.path} className="crumb-wrap">
            <Icon name="right" size={14} />
            <button className="crumb" onClick={() => setPath(b.path)}>
              {b.name}
            </button>
          </span>
        ))}
      </nav>
      <div className="picker-list">
        {q.isLoading ? (
          <Spinner />
        ) : q.isError ? (
          <ErrorState error={q.error} onRetry={() => void q.refetch()} />
        ) : d && d.folders.length === 0 ? (
          <p className="muted pad">{t('folders.noSubfolders')}</p>
        ) : (
          <ul className="list">
            {d?.folders.map((f) => (
              <li key={f.path}>
                <button className="list-btn" onClick={() => setPath(f.path)}>
                  <Icon name="folder" size={18} /> <span className="grow">{f.name}</span>
                  {f.permission === 'none' ? <Icon name="lock" size={14} /> : !rightsOf(f).create && <span className="muted small-text">{t('common.read')}</span>}
                  <Icon name="right" size={16} />
                </button>
              </li>
            ))}
          </ul>
        )}
      </div>
      {d && !writable && path !== '/' && <p className="muted small-text">{t('folders.noWrite')}</p>}
      <p className="small-text">
        {t('folders.destination')}: <strong>{path}</strong>
      </p>
    </Dialog>
  )
}
