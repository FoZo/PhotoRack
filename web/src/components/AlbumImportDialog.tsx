import { useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { api } from '../api/api'
import { ApiError, errorMessage } from '../api/client'
import type { AlbumImport } from '../api/types'
import { useI18n } from '../i18n'
import { copyText } from '../lib/clipboard'
import { SYNOLOGY_EXPORT } from '../lib/synology'
import { useToast } from '../state/toast'
import { Dialog } from './Dialog'
import { Icon } from './Icon'

/** Takes over the albums of Synology Photos from a file exported there with one command. */
export function AlbumImportDialog({ onClose }: { onClose: () => void }) {
  const { t, tn } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const [file, setFile] = useState<File | null>(null)
  const [albums, setAlbums] = useState<AlbumImport[] | null>(null)
  const [picked, setPicked] = useState<Set<number>>(new Set())
  const [busy, setBusy] = useState(false)
  const owners = new Set(albums?.map((a) => a.owner))
  const usable = (albums ?? []).filter((a) => a.found > 0)

  const read = async (f: File) => {
    setBusy(true)
    try {
      const res = await api.importAlbums(f)
      setFile(f)
      setAlbums(res.albums)
      setPicked(new Set(res.albums.filter((a) => a.found > 0).map((a) => a.id)))
    } catch (e) {
      toast.error(e instanceof ApiError && e.status === 400 ? t('albumImport.badFile') : errorMessage(e))
    }
    setBusy(false)
  }
  const run = async () => {
    if (!file) return
    setBusy(true)
    try {
      const res = await api.importAlbums(file, [...picked])
      toast.success(t('albumImport.done', { n: res.albums.filter((a) => a.albumId).length }))
      await qc.invalidateQueries({ queryKey: ['albums'] })
      await qc.invalidateQueries({ queryKey: ['album'] })
      onClose()
    } catch (e) {
      toast.error(errorMessage(e))
      setBusy(false)
    }
  }
  const toggle = (id: number) =>
    setPicked((s) => {
      const n = new Set(s)
      if (!n.delete(id)) n.add(id)
      return n
    })

  return (
    <Dialog
      open
      wide
      onClose={onClose}
      title={t('albumImport.title')}
      footer={
        <>
          <button className="btn" onClick={onClose}>{t('common.cancel')}</button>
          {albums && <button className="btn primary" disabled={busy || picked.size === 0} onClick={() => void run()}>{t('albumImport.run', { n: picked.size })}</button>}
        </>
      }
    >
      {!albums ? (
        <div className="stack">
          <p>{t('albumImport.intro')}</p>
          <p>{t('albumImport.step1')}</p>
          <pre className="codeblock">{SYNOLOGY_EXPORT}</pre>
          <div className="row">
            <button className="btn small" onClick={async () => ((await copyText(SYNOLOGY_EXPORT)) ? toast.success(t('common.copied')) : toast.error(t('common.copyFailed')))}>
              <Icon name="copy" size={16} /> {t('common.copy')}
            </button>
          </div>
          <label className="field">
            <span>{t('albumImport.step2')}</span>
            <input
              type="file"
              accept=".txt,text/plain"
              disabled={busy}
              onChange={(e) => {
                const f = e.target.files?.[0]
                e.target.value = ''
                if (f) void read(f)
              }}
            />
          </label>
        </div>
      ) : (
        <div className="stack">
          <p>{usable.length ? t('albumImport.pick') : t('albumImport.nothing')}</p>
          <ul className="import-albums">
            {albums.map((a) => (
              <li key={a.id}>
                <label className="check top">
                  <input type="checkbox" checked={picked.has(a.id)} disabled={busy || a.found === 0} onChange={() => toggle(a.id)} />
                  <span>
                    {a.name}
                    <small className="muted">
                      {t('albumImport.found', { found: a.found, total: a.items })}
                      {owners.size > 1 && a.owner && ` · ${a.owner}`}
                      {a.exists && ` · ${t('albumImport.exists')}`}
                    </small>
                  </span>
                </label>
                {a.missing.length > 0 && (
                  <details className="small-text muted">
                    <summary>{t('albumImport.missing')}: {tn('items', a.items - a.found)}</summary>
                    <ul>
                      {a.missing.map((m, i) => <li key={i}>{m}</li>)}
                      {a.items - a.found > a.missing.length && <li>…</li>}
                    </ul>
                  </details>
                )}
              </li>
            ))}
          </ul>
        </div>
      )}
    </Dialog>
  )
}
