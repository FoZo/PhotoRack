import { useQuery } from '@tanstack/react-query'
import { useState } from 'react'
import { api, appUrls } from '../api/api'
import { useI18n } from '../i18n'
import { isRealFolder } from '../lib/dropTargets'
import { rightsOf } from '../lib/rights'
import { Dialog } from './Dialog'
import { ErrorState, Spinner } from './common'
import { Icon } from './Icon'

interface Props {
  vaultName: string
  onClose: () => void
  onImport: (paths: string[], mode: 'move' | 'copy') => Promise<void>
}

/** Picks folders and photos from the normal library to encrypt into the open vault. */
export function VaultImportDialog({ vaultName, onClose, onImport }: Props) {
  const { t, tn } = useI18n()
  const [path, setPath] = useState('/personal')
  const [picked, setPicked] = useState<Map<string, { name: string; canMove: boolean }>>(new Map())
  const [mode, setMode] = useState<'move' | 'copy'>('move')
  const [busy, setBusy] = useState(false)
  const q = useQuery({ queryKey: ['browse', 'vault-import', path], queryFn: () => api.browse({ path, limit: 500 }), gcTime: 0 })
  const d = q.data
  const toggle = (p: string, name: string, canMove: boolean) =>
    setPicked((cur) => {
      const n = new Map(cur)
      if (n.has(p)) n.delete(p)
      else n.set(p, { name, canMove })
      return n
    })
  const canMoveAll = [...picked.values()].every((x) => x.canMove)
  const effMode = mode === 'move' && !canMoveAll ? 'copy' : mode
  const go = async () => {
    setBusy(true)
    try {
      await onImport([...picked.keys()], effMode)
      onClose()
    } finally {
      setBusy(false)
    }
  }
  const media = d?.media.filter((m) => m.path) ?? []
  return (
    <Dialog
      open
      wide
      onClose={onClose}
      title={t('vault.importTitle', { name: vaultName })}
      footer={
        <>
          <span className="muted small-text grow">{tn('selected', picked.size)}</span>
          <button className="btn" onClick={onClose}>{t('common.cancel')}</button>
          <button className="btn primary" disabled={picked.size === 0 || busy} onClick={() => void go()}>
            <Icon name="lock" size={16} /> {busy ? t('common.loading') : t('vault.importBtn')}
          </button>
        </>
      }
    >
      <div className="stack">
        <p className="muted small-text">{t('vault.importHint')}</p>
        <nav className="crumbs" aria-label={t('folders.breadcrumbs')}>
          <button className="crumb" onClick={() => setPath('/')}>{t('nav.folders')}</button>
          {(d?.breadcrumbs ?? []).map((b) => (
            <span key={b.path} className="crumb-wrap">
              <Icon name="right" size={14} />
              <button className="crumb" onClick={() => setPath(b.path)}>{b.name}</button>
            </span>
          ))}
        </nav>
        <div className="picker-list">
          {q.isLoading ? (
            <Spinner />
          ) : q.isError ? (
            <ErrorState error={q.error} onRetry={() => void q.refetch()} />
          ) : (
            <>
              <ul className="list">
                {d?.folders
                  .filter((f) => !f.vault && f.permission !== 'none')
                  .map((f) => {
                    const real = isRealFolder(f.path) && rightsOf(f).read
                    return (
                      <li key={f.path} className="row">
                        {real && <input type="checkbox" aria-label={t('folders.selectFolder', { name: f.name })} checked={picked.has(f.path)} onChange={() => toggle(f.path, f.name, rightsOf(d).move)} />}
                        <button className="list-btn grow" onClick={() => setPath(f.path)}>
                          <Icon name="folder" size={18} /> <span className="grow">{f.name}</span>
                          <Icon name="right" size={16} />
                        </button>
                      </li>
                    )
                  })}
              </ul>
              {media.length > 0 && (
                <>
                  <div className="row between">
                    <strong>{tn('items', media.length)}</strong>
                    <button
                      className="btn small ghost"
                      onClick={() =>
                        setPicked((cur) => {
                          const n = new Map(cur)
                          const all = media.every((m) => n.has(m.path!))
                          for (const m of media) {
                            if (all) n.delete(m.path!)
                            else n.set(m.path!, { name: m.name, canMove: rightsOf(m).move })
                          }
                          return n
                        })
                      }
                    >
                      {t('vault.importAll')}
                    </button>
                  </div>
                  <div className="import-grid">
                    {media.map((m) => (
                      <label key={m.id} className={`import-tile${picked.has(m.path!) ? ' on' : ''}`} title={m.name}>
                        <input type="checkbox" checked={picked.has(m.path!)} onChange={() => toggle(m.path!, m.name, rightsOf(m).move)} aria-label={m.name} />
                        <img src={appUrls.thumb(m, 'sm')} alt="" loading="lazy" draggable={false} />
                      </label>
                    ))}
                  </div>
                </>
              )}
              {d && d.folders.length === 0 && media.length === 0 && <p className="muted pad">{t('folders.emptyTitle')}</p>}
            </>
          )}
        </div>
        <fieldset className="conflict-choices">
          <label>
            <input type="radio" name="imode" checked={effMode === 'move'} disabled={!canMoveAll} onChange={() => setMode('move')} /> {t('vault.importMove')}
          </label>
          <label>
            <input type="radio" name="imode" checked={effMode === 'copy'} onChange={() => setMode('copy')} /> {t('vault.importCopy')}
          </label>
        </fieldset>
      </div>
    </Dialog>
  )
}
