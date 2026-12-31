import { useQuery, useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { api } from '../api/api'
import { errorMessage } from '../api/client'
import type { Vault } from '../api/types'
import { useI18n } from '../i18n'
import { joinPath } from '../lib/format'
import { rightsOf } from '../lib/rights'
import { useDialogs } from '../state/confirm'
import { useToast } from '../state/toast'
import { vaultAccess } from '../state/vaultAccess'
import { Dialog } from './Dialog'
import { ErrorState, Spinner } from './common'
import { Icon } from './Icon'
import { VaultFolderPicker } from './VaultPicker'

interface Props {
  title: string
  confirmLabel: string
  initialPath?: string
  /** Paths that must not be chosen as destination (e.g. folders being moved). */
  exclude?: string[]
  /** Offers the own locked folders too, unlocking them first; a place inside one is picked by its virtual path. */
  vaults?: boolean
  onPick: (path: string) => void
  onClose: () => void
}

/** Folder browser dialog based on /browse; can create folders. */
export function FolderPicker({ title, confirmLabel, initialPath = '/', exclude = [], vaults = false, onPick, onClose }: Props) {
  const { t } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const { prompt } = useDialogs()
  const [path, setPath] = useState(initialPath)
  const q = useQuery({ queryKey: ['browse', 'picker', path], queryFn: () => api.browse({ path, limit: 1 }) })
  const vq = useQuery({ queryKey: ['vaults'], queryFn: api.vaults, enabled: vaults, staleTime: 10_000 })
  const [inside, setInside] = useState<Vault | null>(null)
  const [sending, setSending] = useState(false)
  const vaultOf = (p: string) => (vaults && vaultAccess.requestUnlock ? vq.data?.find((v) => v.path === p) : undefined)
  const d = q.data ? { ...q.data, folders: q.data.folders.filter((f) => !f.vault || vaultOf(f.path)) } : undefined
  const enter = (f: { path: string }) => {
    const v = vaultOf(f.path)
    if (!v) setPath(f.path)
    else if (v.locked) vaultAccess.requestUnlock?.(v, setInside)
    else setInside(v)
  }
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

  // The files are being encrypted. The vault is no longer shown: it may lock right after them, and
  // a list still open would ask for the password again.
  if (sending) {
    return (
      <Dialog open onClose={onClose} title={title}>
        <Spinner />
      </Dialog>
    )
  }
  if (inside) {
    return (
      <VaultFolderPicker
        vault={inside}
        title={title}
        confirmLabel={confirmLabel}
        onClose={() => {
          vaultAccess.lockIfLeft?.(inside)
          onClose()
        }}
        onPick={(rel) => {
          setSending(true)
          onPick(rel === '/' ? inside.path : inside.path + rel)
        }}
      />
    )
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
                <button className="list-btn" onClick={() => enter(f)}>
                  <Icon name={f.vault ? 'lock' : 'folder'} size={18} /> <span className="grow">{f.name}</span>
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
