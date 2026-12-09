import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { api } from '../api/api'
import { errorMessage } from '../api/client'
import type { PublicLink, Right, Share } from '../api/types'
import { useI18n } from '../i18n'
import { copyText } from '../lib/clipboard'
import { presetRights } from '../lib/rights'
import { useDialogs } from '../state/confirm'
import { useToast } from '../state/toast'
import { Dialog } from './Dialog'
import { GranteePicker, granteeName } from './GranteePicker'
import { Icon } from './Icon'
import { RightsEditor } from './RightsEditor'

interface Props {
  path: string
  name: string
  isDir: boolean
  onClose: () => void
}

export function ShareDialog({ path, name, isDir, onClose }: Props) {
  const { t } = useI18n()
  const canUsers = isDir && path.startsWith('/personal')
  const [tab, setTab] = useState<'users' | 'link'>(canUsers ? 'users' : 'link')
  return (
    <Dialog open onClose={onClose} title={t('share.title', { name })} wide>
      {canUsers && (
        <div className="tabs" role="tablist">
          <button role="tab" aria-selected={tab === 'users'} className={tab === 'users' ? 'active' : ''} onClick={() => setTab('users')}>
            <Icon name="users" size={16} /> {t('share.withPeople')}
          </button>
          <button role="tab" aria-selected={tab === 'link'} className={tab === 'link' ? 'active' : ''} onClick={() => setTab('link')}>
            <Icon name="link" size={16} /> {t('share.publicLink')}
          </button>
        </div>
      )}
      {tab === 'users' && canUsers ? <PeopleShares path={path} /> : <LinkSection target={{ path }} />}
    </Dialog>
  )
}

function PeopleShares({ path }: { path: string }) {
  const { t } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const shares = useQuery({ queryKey: ['shares'], queryFn: api.shares })
  const mine = (shares.data ?? []).filter((s) => s.path === path)
  const [rights, setRights] = useState<Right[]>(presetRights('viewer', false))

  const add = useMutation({
    mutationFn: (to: { username: string } | { groupId: number }) => api.createShare(path, to, rights),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ['shares'] })
      void qc.invalidateQueries({ queryKey: ['browse'] })
    },
    onError: (e) => toast.error(errorMessage(e)),
  })

  return (
    <div className="stack">
      <div className="stack">
        <span className="muted small-text">{t('rights.preset')}</span>
        <RightsEditor value={rights} onChange={setRights} allowShare={false} />
        <p className="muted small-text">{t('rights.noShareNote')}</p>
      </div>
      <GranteePicker
        busy={add.isPending}
        isTaken={(g) => mine.some((s) => (g.type === 'user' ? s.grantee?.id === g.user.id : s.granteeGroup?.id === g.group.id))}
        onPick={(g) => add.mutate(g.type === 'user' ? { username: g.user.username } : { groupId: g.group.id })}
      />
      <h3 className="subhead">{t('share.sharedWith')}</h3>
      {mine.length === 0 ? <p className="muted">{t('share.nobody')}</p> : <ul className="list">{mine.map((s) => <ShareRow key={s.id} share={s} />)}</ul>}
    </div>
  )
}

export function ShareRow({ share, showPath }: { share: Share; showPath?: boolean }) {
  const { t } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const { confirm } = useDialogs()
  const upd = useMutation({
    mutationFn: (r: Right[]) => api.updateShare(share.id, r),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['shares'] }),
    onError: (e) => toast.error(errorMessage(e)),
  })
  const del = useMutation({
    mutationFn: () => api.deleteShare(share.id),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ['shares'] })
      void qc.invalidateQueries({ queryKey: ['browse'] })
    },
    onError: (e) => toast.error(errorMessage(e)),
  })
  const isGroup = share.granteeType === 'group'
  const who = isGroup ? share.granteeGroup?.name ?? '' : share.grantee ? granteeName(share.grantee) : ''
  return (
    <li className="share-row">
      <Icon name={isGroup ? 'users' : 'user'} size={18} />
      <span className="grow">
        {showPath && <strong>{share.path}</strong>}
        {showPath && ' - '}
        {who}
        {isGroup ? <span className="badge">{t('share.group')}</span> : share.grantee && <span className="muted"> @{share.grantee.username}</span>}
      </span>
      <RightsEditor value={share.rights} onChange={(r) => upd.mutate(r)} allowShare={false} disabled={upd.isPending} />
      <button
        className="icon-btn"
        aria-label={t('share.remove')}
        title={t('share.remove')}
        onClick={async () => {
          if (await confirm({ title: t('share.removeTitle'), message: t('share.removeMsg', { user: who }), confirmLabel: t('share.remove'), danger: true })) del.mutate()
        }}
      >
        <Icon name="trash" size={18} />
      </button>
    </li>
  )
}

function endOfDayIso(date: string): string {
  const d = new Date(`${date}T23:59:59`)
  return d.toISOString()
}

function dateOnly(iso: string | null): string {
  if (!iso) return ''
  const d = new Date(iso)
  const p = (x: number) => String(x).padStart(2, '0')
  return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())}`
}

export function linkUrl(l: PublicLink): string {
  return l.url || `${window.location.origin}/s/${l.token}`
}

export type LinkTarget = { path: string } | { albumId: number }

export function LinkSection({ target }: { target: LinkTarget }) {
  const { t } = useI18n()
  const links = useQuery({ queryKey: ['links'], queryFn: api.links })
  const mine = (links.data ?? []).filter((l) => ('albumId' in target ? l.albumId === target.albumId : l.path === target.path))
  const [creating, setCreating] = useState(false)
  return (
    <div className="stack">
      {mine.map((l) => (
        <LinkEditor key={l.id} link={l} />
      ))}
      {mine.length === 0 && !creating && <p className="muted">{t('share.noLinks')}</p>}
      {creating ? (
        <LinkForm target={target} onDone={() => setCreating(false)} />
      ) : (
        <div>
          <button className="btn" onClick={() => setCreating(true)}>
            <Icon name="plus" size={16} /> {t('share.newLink')}
          </button>
        </div>
      )}
    </div>
  )
}

function LinkForm({ target, onDone }: { target: LinkTarget; onDone: () => void }) {
  const { t } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const [expires, setExpires] = useState('')
  const [password, setPassword] = useState('')
  const [allow, setAllow] = useState(true)
  const create = useMutation({
    mutationFn: () =>
      api.createLink({ ...target, expiresAt: expires ? endOfDayIso(expires) : undefined, password: password || undefined, allowDownload: allow }),
    onSuccess: async (l) => {
      await qc.invalidateQueries({ queryKey: ['links'] })
      await qc.invalidateQueries({ queryKey: ['browse'] })
      if (await copyText(linkUrl(l))) toast.success(t('share.linkCopied'))
      onDone()
    },
    onError: (e) => toast.error(errorMessage(e)),
  })
  return (
    <form
      className="card stack"
      onSubmit={(e) => {
        e.preventDefault()
        create.mutate()
      }}
    >
      <div className="row wrap">
        <label className="field">
          <span>{t('share.expires')}</span>
          <input type="date" value={expires} min={dateOnly(new Date().toISOString())} onChange={(e) => setExpires(e.target.value)} />
        </label>
        <label className="field grow">
          <span>{t('share.linkPassword')}</span>
          <input type="password" value={password} onChange={(e) => setPassword(e.target.value)} autoComplete="new-password" placeholder={t('share.optional')} />
        </label>
      </div>
      <label className="check">
        <input type="checkbox" checked={allow} onChange={(e) => setAllow(e.target.checked)} /> {t('share.allowDownload')}
      </label>
      <div className="row end">
        <button type="button" className="btn" onClick={onDone}>
          {t('common.cancel')}
        </button>
        <button type="submit" className="btn primary" disabled={create.isPending}>
          {t('share.createLink')}
        </button>
      </div>
    </form>
  )
}

export function LinkEditor({ link, showPath, albumLabel }: { link: PublicLink; showPath?: boolean; albumLabel?: string }) {
  const { t, date } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const { confirm } = useDialogs()
  const [expires, setExpires] = useState(dateOnly(link.expiresAt))
  const [password, setPassword] = useState('')
  const [allow, setAllow] = useState(link.allowDownload)
  const url = linkUrl(link)
  const dirty = expires !== dateOnly(link.expiresAt) || allow !== link.allowDownload || password !== ''
  const save = useMutation({
    mutationFn: (body: { expiresAt?: string | null; password?: string; allowDownload?: boolean }) => api.updateLink(link.id, body),
    onSuccess: () => {
      setPassword('')
      toast.success(t('common.saved'))
      void qc.invalidateQueries({ queryKey: ['links'] })
    },
    onError: (e) => toast.error(errorMessage(e)),
  })
  const del = useMutation({
    mutationFn: () => api.deleteLink(link.id),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ['links'] })
      void qc.invalidateQueries({ queryKey: ['browse'] })
    },
    onError: (e) => toast.error(errorMessage(e)),
  })
  const expired = link.expiresAt && new Date(link.expiresAt) < new Date()
  return (
    <div className="card stack link-card">
      {showPath && <strong>{link.path ?? albumLabel}</strong>}
      <div className="row">
        <input className="grow mono" readOnly value={url} aria-label={t('share.publicLink')} onFocus={(e) => e.target.select()} />
        <button
          className="btn"
          onClick={async () => (await copyText(url)) ? toast.success(t('share.linkCopied')) : toast.error(t('common.copyFailed'))}
        >
          <Icon name="copy" size={16} /> {t('share.copy')}
        </button>
      </div>
      <div className="muted small-text">
        {t('share.views', { n: link.views })}
        {link.hasPassword && ` - ${t('share.protected')}`}
        {expired && ` - ${t('share.expired')}`}
        {link.expiresAt && !expired && ` - ${t('share.expiresOn', { date: date(link.expiresAt) })}`}
      </div>
      <div className="row wrap">
        <label className="field">
          <span>{t('share.expires')}</span>
          <input type="date" value={expires} onChange={(e) => setExpires(e.target.value)} />
        </label>
        <label className="field grow">
          <span>{link.hasPassword ? t('share.newPassword') : t('share.linkPassword')}</span>
          <input type="password" value={password} onChange={(e) => setPassword(e.target.value)} autoComplete="new-password" placeholder={t('share.optional')} />
        </label>
      </div>
      <label className="check">
        <input type="checkbox" checked={allow} onChange={(e) => setAllow(e.target.checked)} /> {t('share.allowDownload')}
      </label>
      <div className="row end wrap">
        {link.hasPassword && (
          <button className="btn small" onClick={() => save.mutate({ password: '' })}>
            {t('share.removePassword')}
          </button>
        )}
        <button
          className="btn small danger"
          onClick={async () => {
            if (await confirm({ title: t('share.deleteLinkTitle'), message: t('share.deleteLinkMsg'), confirmLabel: t('common.delete'), danger: true })) del.mutate()
          }}
        >
          {t('share.deleteLink')}
        </button>
        <button
          className="btn small primary"
          disabled={!dirty || save.isPending}
          onClick={() =>
            save.mutate({
              expiresAt: expires ? endOfDayIso(expires) : null,
              allowDownload: allow,
              ...(password ? { password } : {}),
            })
          }
        >
          {t('common.save')}
        </button>
      </div>
    </div>
  )
}
