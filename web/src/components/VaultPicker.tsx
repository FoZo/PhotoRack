import { useQuery } from '@tanstack/react-query'
import { useState } from 'react'
import { api } from '../api/api'
import type { Vault } from '../api/types'
import { useI18n } from '../i18n'
import { vaultRelative } from '../lib/vault'
import { Dialog } from './Dialog'
import { ErrorState, Spinner } from './common'
import { Icon } from './Icon'

interface Props {
  vault: Vault
  title: string
  confirmLabel: string
  /** Virtual paths of folders that cannot be chosen (the folders being moved) and their subtrees. */
  exclude?: string[]
  onPick: (relPath: string) => void
  onClose: () => void
}

/** Folder chooser inside an unlocked vault (vault-relative paths). */
export function VaultFolderPicker({ vault, title, confirmLabel, exclude = [], onPick, onClose }: Props) {
  const { t } = useI18n()
  const [path, setPath] = useState('/')
  const q = useQuery({ queryKey: ['vault', vault.id, 'picker', path], queryFn: () => api.vaultBrowse(vault.id, { path, limit: 1 }), gcTime: 0 })
  const ex = exclude.map((e) => vaultRelative(vault.path, e))
  const blocked = ex.some((e) => path === e || path.startsWith(`${e}/`))
  const d = q.data
  return (
    <Dialog
      open
      onClose={onClose}
      title={title}
      footer={
        <>
          <button className="btn" onClick={onClose}>{t('common.cancel')}</button>
          <button className="btn primary" disabled={blocked || !d} onClick={() => onPick(path)}>{confirmLabel}</button>
        </>
      }
    >
      <nav className="crumbs" aria-label={t('folders.breadcrumbs')}>
        <button className="crumb" onClick={() => setPath('/')}><Icon name="lock" size={14} /> {vault.name}</button>
        {(d?.breadcrumbs ?? []).map((b) => (
          <span key={b.path} className="crumb-wrap">
            <Icon name="right" size={14} />
            <button className="crumb" onClick={() => setPath(vaultRelative(vault.path, b.path))}>{b.name}</button>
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
                <button className="list-btn" onClick={() => setPath(vaultRelative(vault.path, f.path))}>
                  <Icon name="folder" size={18} /> <span className="grow">{f.name}</span>
                  <Icon name="right" size={16} />
                </button>
              </li>
            ))}
          </ul>
        )}
      </div>
      <p className="small-text">{t('folders.destination')}: <strong>{vault.name}{path === '/' ? '' : path}</strong></p>
    </Dialog>
  )
}
