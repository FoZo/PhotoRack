import { useQuery, useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { api } from '../api/api'
import { ApiError, errorMessage } from '../api/client'
import type { AlbumImport, User } from '../api/types'
import { useI18n } from '../i18n'
import { copyText } from '../lib/clipboard'
import { albumsByOwner, preselected, SYNOLOGY_EXPORT } from '../lib/synology'
import { useMe } from '../state/auth'
import { useToast } from '../state/toast'
import { Dialog } from './Dialog'
import { Icon } from './Icon'

/** Takes over the albums of Synology Photos from a file exported there with one command. */
export function AlbumImportDialog({ onClose }: { onClose: () => void }) {
  const { t, tn } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const me = useMe().data?.user
  // With full access an administrator can import for somebody else.
  const canChoose = !!me?.isAdmin && me.fullAccessActive
  const users = useQuery({ queryKey: ['admin', 'users'], queryFn: api.adminUsers, enabled: canChoose })
  const [target, setTarget] = useState<User | null>(null)
  const user = target ?? me
  const who = { username: user?.username ?? '', displayName: user?.displayName ?? '' }
  const [file, setFile] = useState<File | null>(null)
  const [albums, setAlbums] = useState<AlbumImport[] | null>(null)
  const [picked, setPicked] = useState<Set<number>>(new Set())
  const [busy, setBusy] = useState(false)
  const groups = albumsByOwner(albums ?? [], who)
  const usable = (albums ?? []).filter((a) => a.found > 0)

  const read = async (f: File, u: User | null) => {
    setBusy(true)
    try {
      const res = await api.importAlbums(f, undefined, u?.id)
      setFile(f)
      setTarget(u)
      setAlbums(res.albums)
      setPicked(new Set(preselected(albumsByOwner(res.albums, u ?? { username: me?.username ?? '', displayName: me?.displayName ?? '' }))))
    } catch (e) {
      toast.error(e instanceof ApiError && e.status === 400 ? t('albumImport.badFile') : errorMessage(e))
    }
    setBusy(false)
  }
  const run = async () => {
    if (!file) return
    setBusy(true)
    try {
      const res = await api.importAlbums(file, [...picked], target?.id)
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

  const toggleOwner = (ids: number[], on: boolean) =>
    setPicked((s) => {
      const n = new Set(s)
      for (const id of ids) if (on) n.add(id); else n.delete(id)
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
                if (f) void read(f, target)
              }}
            />
          </label>
        </div>
      ) : (
        <div className="stack">
          {canChoose && file && (
            <label className="field">
              <span>{t('albumImport.for')}</span>
              <select value={target?.id ?? me.id} disabled={busy} onChange={(e) => void read(file, users.data?.find((u) => u.id === Number(e.target.value) && u.id !== me.id) ?? null)}>
                <option value={me.id}>{me.displayName || me.username}</option>
                {users.data?.filter((u) => u.id !== me.id && !u.disabled).map((u) => <option key={u.id} value={u.id}>{u.displayName || u.username}</option>)}
              </select>
            </label>
          )}
          {me?.isAdmin && me.fullAccess && !me.fullAccessActive && <p className="muted small-text">{t(me.mfaEmail ? 'twostep.fullNeedsApp' : 'priv.inactiveText')}</p>}
          <p>{usable.length ? t('albumImport.pick') : t('albumImport.nothing')}</p>
          {groups.length > 1 && !target && <p className="muted small-text">{t('albumImport.owners')}</p>}
          {groups.map((g) => {
            const ids = g.albums.filter((a) => a.found > 0).map((a) => a.id)
            const all = ids.length > 0 && ids.every((id) => picked.has(id))
            return (
              <div key={g.owner}>
                {groups.length > 1 && (
                  <label className="check">
                    <input
                      type="checkbox"
                      checked={all}
                      ref={(el) => { if (el) el.indeterminate = !all && ids.some((id) => picked.has(id)) }}
                      disabled={busy || ids.length === 0}
                      onChange={() => toggleOwner(ids, !all)}
                    />
                    <strong>{g.owner || '?'}</strong>
                  </label>
                )}
                <ul className="import-albums">
                  {g.albums.map((a) => (
                    <li key={a.id}>
                      <label className="check top">
                        <input type="checkbox" checked={picked.has(a.id)} disabled={busy || a.found === 0} onChange={() => toggle(a.id)} />
                        <span>
                          {a.name}
                          <small className="muted">
                            {t('albumImport.found', { found: a.found, total: a.items })}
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
            )
          })}
        </div>
      )}
    </Dialog>
  )
}
