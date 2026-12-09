import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { api } from '../api/api'
import { errorMessage } from '../api/client'
import type { Album, AlbumShare } from '../api/types'
import { useI18n } from '../i18n'
import { useDialogs } from '../state/confirm'
import { useToast } from '../state/toast'
import { Dialog } from './Dialog'
import { GranteePicker, granteeName } from './GranteePicker'
import { Icon } from './Icon'
import { LinkSection } from './ShareDialog'
import { Spinner } from './common'

export function AlbumEditDialog({ album, onClose }: { album: Album | null; onClose: (saved?: Album) => void }) {
  const { t } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const [name, setName] = useState(album?.name ?? '')
  const [desc, setDesc] = useState(album?.description ?? '')
  const [busy, setBusy] = useState(false)
  const submit = async (e: React.FormEvent) => {
    e.preventDefault()
    if (!name.trim()) return
    setBusy(true)
    try {
      const saved = album
        ? await api.updateAlbum(album.id, { name: name.trim(), description: desc.trim() })
        : await api.createAlbum({ name: name.trim(), description: desc.trim() || undefined })
      await qc.invalidateQueries({ queryKey: ['albums'] })
      await qc.invalidateQueries({ queryKey: ['album'] })
      toast.success(album ? t('common.saved') : t('albums.created'))
      onClose(saved)
    } catch (err) {
      toast.error(errorMessage(err))
      setBusy(false)
    }
  }
  return (
    <Dialog open onClose={() => onClose()} title={album ? t('albums.edit') : t('albums.new')}>
      <form className="stack" onSubmit={submit}>
        <label className="field">
          <span>{t('albums.name')}</span>
          <input value={name} onChange={(e) => setName(e.target.value)} maxLength={120} required autoFocus />
        </label>
        <label className="field">
          <span>{t('albums.description')}</span>
          <textarea rows={3} value={desc} onChange={(e) => setDesc(e.target.value)} maxLength={1000} />
        </label>
        <div className="row end">
          <button type="button" className="btn" onClick={() => onClose()}>{t('common.cancel')}</button>
          <button className="btn primary" disabled={busy || !name.trim()}>{album ? t('common.save') : t('common.create')}</button>
        </div>
      </form>
    </Dialog>
  )
}

export function AlbumShareDialog({ album, onClose }: { album: Album; onClose: () => void }) {
  const { t } = useI18n()
  const [tab, setTab] = useState<'people' | 'link'>('people')
  return (
    <Dialog open onClose={onClose} title={t('albums.shareTitle', { name: album.name })} wide>
      <div className="tabs" role="tablist">
        <button role="tab" aria-selected={tab === 'people'} className={tab === 'people' ? 'active' : ''} onClick={() => setTab('people')}>
          <Icon name="users" size={16} /> {t('albums.shareWith')}
        </button>
        <button role="tab" aria-selected={tab === 'link'} className={tab === 'link' ? 'active' : ''} onClick={() => setTab('link')}>
          <Icon name="link" size={16} /> {t('albums.publicLink')}
        </button>
      </div>
      {tab === 'people' ? <AlbumPeople album={album} /> : <LinkSection target={{ albumId: album.id }} />}
    </Dialog>
  )
}

function AlbumPeople({ album }: { album: Album }) {
  const { t } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const q = useQuery({ queryKey: ['album', album.id, 'shares'], queryFn: () => api.albumShares(album.id) })
  const [perm, setPerm] = useState<'read' | 'write'>('read')
  const refresh = () => {
    void qc.invalidateQueries({ queryKey: ['album', album.id, 'shares'] })
    void qc.invalidateQueries({ queryKey: ['albums'] })
  }
  const add = useMutation({
    mutationFn: (to: { username: string } | { groupId: number }) => api.createAlbumShare(album.id, to, perm),
    onSuccess: refresh,
    onError: (e) => toast.error(errorMessage(e)),
  })
  const shares = q.data ?? []
  return (
    <div className="stack">
      <label className="field">
        <span>{t('albums.permission')}</span>
        <select value={perm} onChange={(e) => setPerm(e.target.value as 'read' | 'write')}>
          <option value="read">{t('albums.canView')}</option>
          <option value="write">{t('albums.canWrite')}</option>
        </select>
      </label>
      <GranteePicker
        busy={add.isPending}
        isTaken={(g) => shares.some((s) => (g.type === 'user' ? s.grantee?.id === g.user.id : s.granteeGroup?.id === g.group.id))}
        onPick={(g) => add.mutate(g.type === 'user' ? { username: g.user.username } : { groupId: g.group.id })}
      />
      <h3 className="subhead">{t('share.sharedWith')}</h3>
      {q.isLoading ? <Spinner /> : shares.length === 0 ? <p className="muted">{t('share.nobody')}</p> : <ul className="list">{shares.map((s) => <AlbumShareRow key={s.id} albumId={album.id} share={s} onChanged={refresh} />)}</ul>}
    </div>
  )
}

function AlbumShareRow({ albumId, share, onChanged }: { albumId: number; share: AlbumShare; onChanged: () => void }) {
  const { t } = useI18n()
  const toast = useToast()
  const { confirm } = useDialogs()
  const isGroup = share.granteeType === 'group'
  const who = isGroup ? share.granteeGroup?.name ?? '' : share.grantee ? granteeName(share.grantee) : ''
  const upd = async (p: 'read' | 'write') => {
    try {
      await api.updateAlbumShare(albumId, share.id, p)
      onChanged()
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }
  const del = async () => {
    if (!(await confirm({ title: t('share.removeTitle'), message: t('share.removeMsg', { user: who }), confirmLabel: t('share.remove'), danger: true }))) return
    try {
      await api.deleteAlbumShare(albumId, share.id)
      onChanged()
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }
  return (
    <li className="share-row">
      <Icon name={isGroup ? 'users' : 'user'} size={18} />
      <span className="grow">
        {who}
        {isGroup ? <span className="badge">{t('share.group')}</span> : share.grantee && <span className="muted"> @{share.grantee.username}</span>}
      </span>
      <select aria-label={t('albums.permission')} value={share.permission} onChange={(e) => void upd(e.target.value as 'read' | 'write')}>
        <option value="read">{t('albums.canView')}</option>
        <option value="write">{t('albums.canWrite')}</option>
      </select>
      <button className="icon-btn" aria-label={t('share.remove')} title={t('share.remove')} onClick={() => void del()}>
        <Icon name="trash" size={18} />
      </button>
    </li>
  )
}
