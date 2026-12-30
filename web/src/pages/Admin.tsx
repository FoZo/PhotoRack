import { useQuery, useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { useSearchParams } from 'react-router-dom'
import { api } from '../api/api'
import { errorMessage } from '../api/client'
import type { User } from '../api/types'
import { Dialog } from '../components/Dialog'
import { Menu } from '../components/Menu'
import { ErrorState, PageBar, Spinner } from '../components/common'
import { ApiError } from '../api/client'
import { auditLabel } from '../lib/audit'
import { reopenSite, useMe } from '../state/auth'
import type { TKey } from '../i18n'
import { useI18n } from '../i18n'
import { formatBytes } from '../lib/format'
import { useDialogs } from '../state/confirm'
import { useToast } from '../state/toast'
import { AclTab } from './AdminAcl'
import { BackupsCard, DedupeCard } from './AdminDedupe'
import { ServerBackupTab } from './AdminBackup'
import { FilmsTab } from './AdminFilms'
import { LoginPageTab } from './AdminLogin'
import { ProcessingCard } from './AdminProcessing'
import { GroupsTab } from './AdminGroups'
import { splitIps } from '../lib/ipList'
import { USERNAME_PATTERN, usernameFrom } from '../lib/username'
import { SecurityTab } from './AdminSecurity'
import { StorageTab, UpdatesTab } from './AdminSystem'
import { useMetaInfo } from '../state/features'
import { useStorageAlert, useUpdateState } from '../state/updates'

export function AdminPage() {
  const { t } = useI18n()
  const tabs = ['users', 'groups', 'acl', 'status', 'storage', 'backups', 'updates', 'security', 'login', 'films', 'audit'] as const
  const [params] = useSearchParams()
  const wanted = params.get('tab')
  const [tab, setTab] = useState<(typeof tabs)[number]>(tabs.find((x) => x === wanted) ?? 'users')
  const upd = useUpdateState()
  const stor = useStorageAlert()
  const info = useMetaInfo()
  return (
    <div className="page scroll">
      <PageBar title={t('nav.admin')} />
      <div className="admin-layout">
        <div className="tabs" role="tablist">
          {tabs.map((k) => (
            <button key={k} role="tab" aria-selected={tab === k} className={tab === k ? 'active' : ''} onClick={() => setTab(k)}>
              {t(`admin.tab.${k}`)}
              {k === 'updates' && upd.available && <span className="badge fa" title={t('upd.badge')}>{upd.latest?.version}</span>}
              {k === 'storage' && stor.data && stor.data.level !== 'ok' && <span className={`dot ${stor.data.level}`} aria-label={t(`stor.level.${stor.data.level}` as TKey)} />}
            </button>
          ))}
        </div>
        <div className="pad-x">
          {tab === 'users' && <UsersTab />}
          {tab === 'groups' && <GroupsTab />}
          {tab === 'acl' && <AclTab />}
          {tab === 'status' && <StatusTab />}
          {tab === 'storage' && <StorageTab />}
          {tab === 'backups' && <ServerBackupTab />}
          {tab === 'updates' && <UpdatesTab />}
          {tab === 'security' && <SecurityTab />}
          {tab === 'login' && <LoginPageTab />}
          {tab === 'films' && <FilmsTab />}
          {tab === 'audit' && <AuditTab />}
          <footer className="admin-footer muted small-text">{t('admin.footerVersion', { v: info.data?.version ?? '' })}{info.data?.commit ? ` (${info.data.commit})` : ''}</footer>
        </div>
      </div>
    </div>
  )
}

function UsersTab() {
  const { t, date } = useI18n()
  const qc = useQueryClient()
  const toast = useToast()
  const { confirm, prompt } = useDialogs()
  const q = useQuery({ queryKey: ['admin', 'users'], queryFn: api.adminUsers })
  const [editing, setEditing] = useState<User | 'new' | null>(null)
  const reload = () => qc.invalidateQueries({ queryKey: ['admin'] })
  const patch = async (u: User, b: Parameters<typeof api.adminUpdateUser>[1], msg?: string) => {
    try {
      await api.adminUpdateUser(u.id, b)
      if (msg) toast.success(msg)
      await reload()
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }
  const [deleting, setDeleting] = useState<User | null>(null)
  const del = async (u: User, files: boolean) => {
    try {
      await api.adminDeleteUser(u.id, files)
      setDeleting(null)
      await reload()
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }
  // The server refuses these too; the button says why instead of failing afterwards.
  const meUser = useMe().data?.user
  const meId = meUser?.id
  const loginAs = async (u: User) => {
    const name = u.displayName || u.username
    if (!(await confirm({ title: t('acting.button'), message: t('acting.confirm', { name }), confirmLabel: t('acting.button') }))) return
    try {
      await api.adminLoginAs(u.id)
      reopenSite('/')
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }
  const users = q.data ?? []
  const admins = users.filter((x) => x.isAdmin && !x.disabled).length
  const fullAccounts = users.filter((x) => x.fullAccess && !x.disabled).length
  const whyNotDelete = (u: User): string | null =>
    u.id === meId ? t('admin.cannotDeleteSelf')
      : u.isAdmin && !u.disabled && admins <= 1 ? t('admin.cannotDeleteLastAdmin')
        : u.fullAccess && !u.disabled && fullAccounts <= 1 ? t('admin.cannotDeleteLastFull')
          : null
  const resetPw = async (u: User) => {
    const pw = await prompt({ title: t('admin.resetPassword'), label: t('admin.newPasswordFor', { name: u.username }), secret: true, validate: (v) => (v.length >= 10 ? null : t('settings.pwShort')) })
    if (pw) await patch(u, { password: pw }, t('common.saved'))
  }
  const reset2fa = async (u: User) => {
    if (await confirm({ title: t('admin.reset2fa'), message: t('admin.reset2faMsg', { name: u.username }), danger: true, confirmLabel: t('admin.reset2fa') })) await patch(u, { resetTotp: true }, t('common.saved'))
  }
  if (q.isLoading) return <Spinner />
  if (q.isError) return <ErrorState error={q.error} onRetry={() => void q.refetch()} />
  return (
    <div className="stack">
      <div><button className="btn primary" onClick={() => setEditing('new')}>{t('admin.createUser')}</button></div>
      <div className="table-wrap">
        <table className="table users-table">
          <thead><tr><th>{t('common.username')}</th><th>{t('settings.role')}</th><th>{t('admin.userGroups')}</th><th>2FA</th><th>{t('settings.storage')}</th><th className="created">{t('admin.created')}</th><th /></tr></thead>
          <tbody>
            {(q.data ?? []).map((u) => (
              <tr key={u.id} className={u.disabled ? 'dim' : ''}>
                <td data-label={t('common.username')}>
                  <div className="user-cell">
                    <strong>{u.username}</strong>
                    {u.displayName && u.displayName !== u.username && <span className="muted small-text">{u.displayName}</span>}
                    {u.disabled && <span className="badge">{t('admin.disabled')}</span>}
                    {u.fullAccess && u.fullAccessActive && <span className="badge fa" title={t('fa.badgeHint')}>{t('fa.badge')}</span>}
                    {u.fullAccess && !u.fullAccessActive && <span className="badge fa-off" title={t('fa.how')}>{t('fa.inactiveBadge')}</span>}
                  </div>
                </td>
                <td data-label={t('settings.role')}>{u.isAdmin ? t('settings.admin') : t('settings.user')}</td>
                <td data-label={t('admin.userGroups')}>{(u.groups ?? []).length ? <span className="row wrap">{(u.groups ?? []).map((g) => <span key={g.id} className="chip static">{g.name}</span>)}</span> : <span className="muted">-</span>}</td>
                <td data-label="2FA">{u.totpEnabled ? t('common.yes') : u.mfaEmail ? `${t('common.yes')} (${t('twostep.email')})` : t('common.no')}</td>
                <td data-label={t('settings.storage')}>{formatBytes(u.usedBytes)}{u.quotaBytes ? ` / ${formatBytes(u.quotaBytes)}` : ''}</td>
                <td className="created" data-label={t('admin.created')}>{date(u.createdAt)}</td>
                <td className="actions">
                  {meUser?.fullAccessActive && u.id !== meId && !u.isAdmin && !u.fullAccess && !u.disabled && <button className="btn small" onClick={() => void loginAs(u)}>{t('acting.button')}</button>}
                  <button className="btn small" onClick={() => setEditing(u)}>{t('admin.edit')}</button>
                  <Menu
                    label={`${t('common.more')}: ${u.username}`}
                    items={[
                      { label: t('admin.resetPassword'), icon: 'lock', onClick: () => void resetPw(u) },
                      { label: t('admin.reset2fa'), icon: 'shield', hidden: !u.totpEnabled && !u.mfaEmail, onClick: () => void reset2fa(u) },
                      { label: u.disabled ? t('admin.enable') : t('admin.disable'), icon: 'user', onClick: () => void patch(u, { disabled: !u.disabled }) },
                      { label: t('common.delete'), icon: 'trash', danger: true, disabledReason: whyNotDelete(u), onClick: () => setDeleting(u) },
                    ]}
                  />
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      {deleting && <DeleteUserDialog user={deleting} onClose={() => setDeleting(null)} onDelete={(files) => del(deleting, files)} />}
      {editing && <UserDialog user={editing === 'new' ? null : editing} onClose={() => setEditing(null)} onSaved={() => { setEditing(null); void reload() }} />}
    </div>
  )
}

function DeleteUserDialog({ user, onClose, onDelete }: { user: User; onClose: () => void; onDelete: (files: boolean) => Promise<void> }) {
  const { t } = useI18n()
  const [files, setFiles] = useState(true)
  const [busy, setBusy] = useState(false)
  return (
    <Dialog
      open
      onClose={onClose}
      title={t('admin.deleteUser', { name: user.username })}
      footer={
        <>
          <button className="btn" onClick={onClose}>{t('common.cancel')}</button>
          <button className="btn danger" disabled={busy} onClick={() => { setBusy(true); void onDelete(files).finally(() => setBusy(false)) }}>{t('common.delete')}</button>
        </>
      }
    >
      <p>{t('admin.deleteUserMsg', { name: user.username })}</p>
      <fieldset className="conflict-choices">
        <label><input type="radio" name="delete-files" checked={files} onChange={() => setFiles(true)} /> {t('admin.deleteToTrash')}</label>
        <label><input type="radio" name="delete-files" checked={!files} onChange={() => setFiles(false)} /> {t('admin.deleteKeepFiles', { name: user.username })}</label>
      </fieldset>
    </Dialog>
  )
}

function UserDialog({ user, onClose, onSaved }: { user: User | null; onClose: () => void; onSaved: () => void }) {
  const { t } = useI18n()
  const toast = useToast()
  const [username, setUsername] = useState(user?.username ?? '')
  const [displayName, setDisplayName] = useState(user?.displayName ?? '')
  // A new user's username follows the name until it is edited by hand.
  const [usernameEdited, setUsernameEdited] = useState(false)
  const changeName = (v: string) => {
    setDisplayName(v)
    if (!user && !usernameEdited) setUsername(usernameFrom(v))
  }
  const [password, setPassword] = useState('')
  const [isAdmin, setIsAdmin] = useState(user?.isAdmin ?? false)
  const groups = useQuery({ queryKey: ['admin', 'groups'], queryFn: api.adminGroups })
  const [groupIds, setGroupIds] = useState<number[]>(user?.groups?.map((g) => g.id) ?? [])
  const [quota, setQuota] = useState(user?.quotaBytes ? String(Math.round(user.quotaBytes / 1073741824)) : '')
  const meUser = useMe().data?.user
  // only an effective full-access admin may change the flag, and only on existing accounts
  const canFullAccess = !!user && !!meUser?.fullAccessActive
  const [fullAccess, setFullAccess] = useState(user?.fullAccess ?? false)
  // the own list is changed in Settings, where it needs the password
  const canSetIps = !!user?.allowedIps && user.id !== meUser?.id && (!user.fullAccess || !!meUser?.fullAccessActive)
  const [ips, setIps] = useState(user?.allowedIps?.join('\n') ?? '')
  const submit = async (e: React.FormEvent) => {
    e.preventDefault()
    const quotaBytes = quota.trim() ? Math.round(Number(quota) * 1073741824) : null
    try {
      if (user) await api.adminUpdateUser(user.id, { displayName, isAdmin, quotaBytes, groupIds, ...(canSetIps ? { allowedIps: splitIps(ips) } : {}), ...(canFullAccess && fullAccess !== !!user.fullAccess ? { fullAccess } : {}) })
      else await api.adminCreateUser({ username, password, displayName: displayName || undefined, isAdmin, quotaBytes, groupIds })
      onSaved()
    } catch (err) {
      toast.error(err instanceof ApiError && err.status === 409 ? t('fa.lastAccount') : errorMessage(err))
    }
  }
  return (
    <Dialog open onClose={onClose} title={user ? t('admin.editUser', { name: user.username }) : t('admin.createUser')}>
      <form className="stack" onSubmit={submit}>
        <label className="field"><span>{t('settings.displayName')}</span><input value={displayName} onChange={(e) => changeName(e.target.value)} autoFocus={!user} /></label>
        {!user && (
          <label className="field">
            <span>{t('common.username')}</span>
            <input value={username} onChange={(e) => { setUsernameEdited(true); setUsername(e.target.value.toLowerCase()) }} pattern={USERNAME_PATTERN} title={t('admin.usernameHint')} autoCapitalize="none" autoCorrect="off" spellCheck={false} required />
            <small className="muted">{t('admin.usernameHint')}</small>
          </label>
        )}
        {!user && <label className="field"><span>{t('common.password')}</span><input type="password" value={password} onChange={(e) => setPassword(e.target.value)} minLength={10} autoComplete="new-password" required /></label>}
        <label className="field"><span>{t('admin.quotaGb')}</span><input type="number" min={0} step="any" value={quota} onChange={(e) => setQuota(e.target.value)} placeholder={t('admin.unlimited')} /></label>
        {(groups.data ?? []).filter((g) => !g.builtin).length > 0 && (
          <fieldset className="ext-group">
            <legend>{t('admin.userGroups')}</legend>
            <div className="multi-list">
              {(groups.data ?? []).filter((g) => !g.builtin).map((g) => (
                <label key={g.id} className="check">
                  <input type="checkbox" checked={groupIds.includes(g.id)} onChange={() => setGroupIds(groupIds.includes(g.id) ? groupIds.filter((x) => x !== g.id) : [...groupIds, g.id])} /> {g.name}
                </label>
              ))}
            </div>
          </fieldset>
        )}
        <label className="check"><input type="checkbox" checked={isAdmin} onChange={(e) => setIsAdmin(e.target.checked)} /> {t('settings.admin')}</label>
        {canSetIps && (
          <label className="field">
            <span>{t('ips.title')}</span>
            <textarea className="code-input" rows={3} value={ips} placeholder={t('ips.everywhere')} onChange={(e) => setIps(e.target.value)} spellCheck={false} />
            <small className="muted">{t('ips.adminHint')}</small>
          </label>
        )}
        {canFullAccess && (
          <fieldset className="ext-group">
            <legend>{t('fa.title')}</legend>
            <label className="check"><input type="checkbox" checked={fullAccess} onChange={(e) => setFullAccess(e.target.checked)} /> {t('fa.grant')}</label>
            <p className="muted small-text">{t('fa.explain')}</p>
            <p className={fullAccess && !user?.totpEnabled && !user?.hasPasskey ? 'form-error' : 'muted small-text'}>{t('fa.how')}</p>
          </fieldset>
        )}
        <div className="row end"><button type="button" className="btn" onClick={onClose}>{t('common.cancel')}</button><button className="btn primary">{t('common.save')}</button></div>
      </form>
    </Dialog>
  )
}

function StatusTab() {
  const { t, dateTime } = useI18n()
  const toast = useToast()
  const q = useQuery({ queryKey: ['admin', 'status'], queryFn: api.adminStatus, refetchInterval: 5000 })
  if (q.isLoading) return <Spinner />
  if (q.isError || !q.data) return <ErrorState error={q.error} onRetry={() => void q.refetch()} />
  const s = q.data
  const used = s.disk.dataTotalBytes - s.disk.dataFreeBytes
  const pct = s.disk.dataTotalBytes ? Math.round((used / s.disk.dataTotalBytes) * 100) : 0
  const up = s.uptimeSec
  return (
    <div className="stack">
      <div className="stat-grid">
        <div className="card"><h3>{t('admin.library')}</h3><dl className="kv"><dt>{t('common.photos')}</dt><dd>{s.media.images}</dd><dt>RAW</dt><dd>{s.media.raw}</dd><dt>{t('common.videos')}</dt><dd>{s.media.videos}</dd><dt>{t('common.size')}</dt><dd>{formatBytes(s.media.totalBytes)}</dd></dl></div>
        <div className="card"><h3>{t('admin.queues')}</h3><dl className="kv"><dt>{t('admin.q.metadata')}</dt><dd>{s.queue.metadata}</dd><dt>{t('admin.q.thumbnails')}</dt><dd>{s.queue.thumbnails}</dd><dt>{t('admin.q.hash')}</dt><dd>{s.queue.hash}</dd><dt>{t('admin.q.transcode')}</dt><dd>{s.queue.transcode}</dd></dl></div>
        <div className="card"><h3>{t('admin.server')}</h3><dl className="kv"><dt>{t('admin.version')}</dt><dd>{s.version}</dd><dt>{t('admin.uptime')}</dt><dd>{Math.floor(up / 86400)}d {Math.floor((up % 86400) / 3600)}h {Math.floor((up % 3600) / 60)}m</dd>{Object.entries(s.tools ?? {}).map(([k, v]) => [<dt key={`k${k}`}>{k}</dt>, <dd key={`v${k}`}>{v || t('admin.missing')}</dd>])}</dl></div>
        <div className="card"><h3>{t('admin.disk')}</h3><div className="progress" role="progressbar" aria-valuenow={pct} aria-valuemin={0} aria-valuemax={100}><div style={{ width: `${pct}%` }} /></div><p className="small-text">{formatBytes(used)} / {formatBytes(s.disk.dataTotalBytes)} ({formatBytes(s.disk.dataFreeBytes)} {t('admin.free')})</p></div>
      </div>
      <ProcessingCard />
      <BackupsCard />
      <DedupeCard />
      <div className="card stack">
        <h3>{t('admin.scan')}</h3>
        <p>{s.scan.running ? t('admin.scanRunning') : t('admin.scanIdle')} - {t('admin.lastScan')}: {s.scan.lastFullScanAt ? dateTime(s.scan.lastFullScanAt) : t('common.never')}{s.scan.lastDurationMs ? ` (${Math.round(s.scan.lastDurationMs / 1000)}s)` : ''}</p>
        <div><button className="btn primary" disabled={s.scan.running} onClick={async () => { try { await api.adminRescan(); toast.success(t('admin.scanStarted')); void q.refetch() } catch (e) { toast.error(errorMessage(e)) } }}>{t('admin.rescan')}</button></div>
      </div>
      {s.faces?.enabled && (
        <div className="card stack">
          <h3>{t('admin.faces')}</h3>
          <p>{t('admin.facesStatus', { n: s.faces.detected, q: s.faces.queue })}{!s.faces.mlReachable && <span className="form-error"> {t('admin.facesOffline')}</span>}</p>
          <FaceVideosSwitch onChange={() => void q.refetch()} />
          <div><button className="btn" onClick={async () => { try { await api.adminReindexFaces(); toast.success(t('admin.reindexStarted')); void q.refetch() } catch (e) { toast.error(errorMessage(e)) } }}>{t('admin.reindexFaces')}</button></div>
        </div>
      )}
    </div>
  )
}

/** Faces in videos: off by default, each video costs about as much as six photos once. */
function FaceVideosSwitch({ onChange }: { onChange: () => void }) {
  const { t } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const settings = useQuery({ queryKey: ['admin', 'settings'], queryFn: api.adminSettings })
  const toggle = async (on: boolean) => {
    try {
      await api.adminSaveSettings({ faceVideos: on })
      await qc.invalidateQueries({ queryKey: ['admin', 'settings'] })
      onChange()
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }
  return (
    <div>
      <label className="check">
        <input type="checkbox" checked={settings.data?.faceVideos ?? false} disabled={!settings.data} onChange={(e) => void toggle(e.target.checked)} /> {t('admin.facesVideos')}
      </label>
      <p className="muted small-text">{t('admin.facesVideosNote')}</p>
    </div>
  )
}

function AuditTab() {
  const { t, dateTime } = useI18n()
  const [page, setPage] = useState(0)
  const size = 50
  const q = useQuery({ queryKey: ['admin', 'audit', page], queryFn: () => api.adminAudit(page * size, size), placeholderData: (p) => p })
  if (q.isLoading) return <Spinner />
  if (q.isError || !q.data) return <ErrorState error={q.error} onRetry={() => void q.refetch()} />
  const pages = Math.max(1, Math.ceil(q.data.total / size))
  return (
    <div className="stack">
      <div className="table-wrap">
        <table className="table">
          <thead><tr><th>{t('admin.time')}</th><th>{t('common.username')}</th><th>IP</th><th>{t('admin.action')}</th><th>{t('admin.target')}</th><th>{t('admin.details')}</th></tr></thead>
          <tbody>
            {q.data.entries.map((e) => (
              <tr key={e.id}><td data-label={t('admin.time')}>{dateTime(e.time)}</td><td data-label={t('common.username')}>{e.username}</td><td data-label="IP">{e.ip}</td><td data-label={t('admin.action')}>{auditLabel(e.action, (k) => t(k as TKey))}</td><td data-label={t('admin.target')}>{e.target}</td><td data-label={t('admin.details')}>{e.details}</td></tr>
            ))}
          </tbody>
        </table>
      </div>
      <div className="row center">
        <button className="btn small" disabled={page === 0} onClick={() => setPage(page - 1)}>{t('common.previous')}</button>
        <span>{page + 1} / {pages}</span>
        <button className="btn small" disabled={page + 1 >= pages} onClick={() => setPage(page + 1)}>{t('common.next')}</button>
      </div>
    </div>
  )
}
