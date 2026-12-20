import { useQuery, useQueryClient } from '@tanstack/react-query'
import { useEffect, useMemo, useState } from 'react'
import { api } from '../api/api'
import { errorMessage } from '../api/client'
import type { AclEntry, Right } from '../api/types'
import { Dialog } from '../components/Dialog'
import { FolderTree } from '../components/FolderTree'
import { Icon } from '../components/Icon'
import { RightsEditor, rightsLabel } from '../components/RightsEditor'
import { ErrorState, Spinner } from '../components/common'
import { useI18n } from '../i18n'
import { useDialogs } from '../state/confirm'
import { useToast } from '../state/toast'

const ROOT = '/shared'

interface Rule {
  type: 'user' | 'group'
  id: number
  name: string
  rights: Right[]
}

const toRule = (e: AclEntry): Rule => ({ type: e.subject.type, id: e.subject.id, name: e.subject.name ?? `#${e.subject.id}`, rights: e.rights })
const sameRules = (a: Rule[], b: Rule[]) => a.length === b.length && a.every((r, i) => r.type === b[i].type && r.id === b[i].id && r.rights.join() === b[i].rights.join())

/** Nearest ancestor folder (above path, up to /shared) that has at least one rule. */
export function inheritedFrom(path: string, entries: { path: string }[]): string | null {
  let p = path
  while (p.length > ROOT.length) {
    p = p.slice(0, p.lastIndexOf('/'))
    if (entries.some((e) => e.path === p)) return p
  }
  return null
}

export function AclTab() {
  const { t } = useI18n()
  const [selected, setSelected] = useState(ROOT)
  const acl = useQuery({ queryKey: ['admin', 'acl', 'all'], queryFn: () => api.adminAcl() })
  if (acl.isLoading) return <Spinner />
  if (acl.isError) return <ErrorState error={acl.error} onRetry={() => void acl.refetch()} />
  const entries = acl.data?.entries ?? []
  return (
    <div className="stack">
      <div className="callout" role="note">
        <Icon name="lock" size={20} />
        <div>
          <strong>{t('admin.aclClosedTitle')}</strong>
          <p className="muted">{t('admin.aclClosedText')}</p>
        </div>
      </div>
      <div className="acl-layout">
        <section className="card acl-tree">
          <h3>{t('admin.aclTree')}</h3>
          <FolderTree root={ROOT} rootName={t('admin.sharedRoot')} selected={selected} onSelect={setSelected} label={t('admin.aclTree')} />
        </section>
        <div className="stack acl-main">
          <FolderRules key={selected} path={selected} entries={entries} />
          <Effective path={selected} />
        </div>
      </div>
      <Orphans entries={entries.filter((e) => e.missing)} all={entries} />
    </div>
  )
}

function FolderRules({ path, entries }: { path: string; entries: AclEntry[] }) {
  const { t } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const users = useQuery({ queryKey: ['admin', 'users'], queryFn: api.adminUsers })
  const groups = useQuery({ queryKey: ['admin', 'groups'], queryFn: api.adminGroups })
  const saved = useMemo(() => entries.filter((e) => e.path === path).map(toRule), [entries, path])
  const [draft, setDraft] = useState<Rule[]>(saved)
  const [pick, setPick] = useState('')
  const [busy, setBusy] = useState(false)
  useEffect(() => setDraft(saved), [saved])
  const dirty = !sameRules(draft, saved)
  const inherited = path !== ROOT ? inheritedFrom(path, entries) : null
  const inheritedRules = inherited ? entries.filter((e) => e.path === inherited).map(toRule) : []
  // A user decides at the deepest folder with a rule for them, personal or through a group: a rule
  // here replaces the inherited ones of everybody it applies to (the others keep inheriting).
  const inGroup = (gid: number, uid: number) => {
    const g = groups.data?.find((x) => x.id === gid)
    return !!g && (g.builtin || g.members.some((m) => m.id === uid))
  }
  const overridden = (r: Rule) =>
    r.type === 'user'
      ? draft.some((d) => (d.type === 'user' && d.id === r.id) || (d.type === 'group' && inGroup(d.id, r.id)))
      : draft.some((d) => d.type === 'group' && d.id === r.id)
  // An inherited rule is changed or taken away for this folder by giving its subject a rule here.
  const overrideHere = (r: Rule, rights: Right[]) => setDraft([...draft, { ...r, rights }])
  const inheritedList = inherited && (
    <div className="inherited">
      <strong className="small-text">{t('admin.aclInheritedFrom', { path: inherited })}</strong>
      {draft.length > 0 && <p className="muted small-text">{t('admin.aclInheritedNote')}</p>}
      <ul className="list">
        {inheritedRules.map((r) => (
          <li key={`${r.type}${r.id}`} className={overridden(r) ? 'dim' : undefined}>
            <Icon name={r.type === 'group' ? 'users' : 'user'} size={16} /> <span className="grow">{r.name}</span>
            {overridden(r) && <span className="badge">{t('admin.aclOverridden')}</span>}
            <span className="badge">{r.rights.length ? rightsLabel(t, r.rights) : t('preset.none')}</span>
            {!overridden(r) && (
              <>
                <button className="icon-btn" aria-label={`${r.name}: ${t('admin.aclEditHere')}`} title={t('admin.aclEditHere')} onClick={() => overrideHere(r, r.rights)}>
                  <Icon name="edit" size={16} />
                </button>
                {r.rights.length > 0 && (
                  <button className="icon-btn" aria-label={`${r.name}: ${t('admin.aclBlockHere')}`} title={t('admin.aclBlockHere')} onClick={() => overrideHere(r, [])}>
                    <Icon name="trash" size={16} />
                  </button>
                )}
              </>
            )}
          </li>
        ))}
      </ul>
    </div>
  )

  const taken = (type: string, id: number) => draft.some((r) => r.type === type && r.id === id)
  const add = () => {
    const [type, idStr] = pick.split(':')
    const id = Number(idStr)
    const name = type === 'group' ? groups.data?.find((g) => g.id === id)?.name : users.data?.find((u) => u.id === id)?.username
    if (!name || taken(type, id)) return
    setDraft([...draft, { type: type as 'user' | 'group', id, name, rights: ['read'] }])
    setPick('')
  }
  const save = async () => {
    setBusy(true)
    try {
      await api.adminSaveFolderAcl(path, draft.map((r) => ({ subject: { type: r.type, id: r.id }, rights: r.rights })))
      toast.success(t('admin.aclSaved'))
      await qc.invalidateQueries({ queryKey: ['admin', 'acl'] })
      await qc.invalidateQueries({ queryKey: ['browse'] })
    } catch (e) {
      toast.error(errorMessage(e))
    } finally {
      setBusy(false)
    }
  }
  return (
    <section className="card stack">
      <h3>{t('admin.aclFolder', { path })}</h3>
      {draft.length === 0 ? (
        <>
          <p className="muted">{t('admin.aclNoRules')}</p>
          {path === ROOT || !inherited ? <p className="muted">{t('admin.aclInheritedNone')}</p> : inheritedList}
        </>
      ) : (
        <ul className="list acl-rules">
          {draft.map((r, i) => (
            <li key={`${r.type}${r.id}`} className="share-row">
              <Icon name={r.type === 'group' ? 'users' : 'user'} size={18} />
              <span className="grow">
                {r.name}
                {r.type === 'group' && <span className="badge">{t('admin.aclGroupBadge')}</span>}
              </span>
              <RightsEditor allowNone value={r.rights} onChange={(rights) => setDraft(draft.map((x, k) => (k === i ? { ...x, rights } : x)))} label={`${r.name}: ${t('rights.preset')}`} />
              <button className="icon-btn" aria-label={t('common.remove')} title={t('common.remove')} onClick={() => setDraft(draft.filter((_, k) => k !== i))}>
                <Icon name="trash" size={18} />
              </button>
            </li>
          ))}
        </ul>
      )}
      {draft.length > 0 && inheritedList}
      <div className="row wrap">
        <label className="field grow">
          <span>{t('admin.aclSubject')}</span>
          <select value={pick} onChange={(e) => setPick(e.target.value)}>
            <option value="">{t('admin.aclPickSubject')}</option>
            <optgroup label={t('admin.aclGroups')}>
              {(groups.data ?? []).filter((g) => !taken('group', g.id)).map((g) => <option key={g.id} value={`group:${g.id}`}>{g.name}</option>)}
            </optgroup>
            <optgroup label={t('admin.aclUsers')}>
              {(users.data ?? []).filter((u) => !taken('user', u.id)).map((u) => <option key={u.id} value={`user:${u.id}`}>{u.username}{u.displayName ? ` (${u.displayName})` : ''}</option>)}
            </optgroup>
          </select>
        </label>
        <button className="btn self-end" disabled={!pick} onClick={add}><Icon name="plus" size={16} /> {t('admin.aclAddRule')}</button>
      </div>
      <p className="muted small-text">{t('admin.aclInheritHint')}</p>
      <div className="row end">
        <button className="btn" disabled={!dirty || busy} onClick={() => setDraft(saved)}>{t('admin.aclRevert')}</button>
        <button className="btn primary" disabled={!dirty || busy} onClick={() => void save()}>{t('admin.aclSave')}</button>
      </div>
    </section>
  )
}

function Effective({ path }: { path: string }) {
  const { t } = useI18n()
  const q = useQuery({ queryKey: ['admin', 'acl', 'effective', path], queryFn: () => api.adminEffective(path) })
  const users = useQuery({ queryKey: ['admin', 'users'], queryFn: api.adminUsers })
  return (
    <section className="card stack">
      <h3>{t('admin.aclEffective')}</h3>
      {q.isLoading ? (
        <Spinner />
      ) : q.isError ? (
        <ErrorState error={q.error} onRetry={() => void q.refetch()} />
      ) : (
        <div className="table-wrap">
          <table className="table">
            <thead><tr><th>{t('admin.aclEffectiveUser')}</th><th>{t('admin.aclEffectiveRights')}</th><th>{t('admin.aclEffectiveSource')}</th></tr></thead>
            <tbody>
              {(q.data?.users ?? []).map((u) => {
                const isAdmin = users.data?.find((x) => x.id === u.id)?.isAdmin
                return (
                  <tr key={u.id}>
                    <td data-label={t('admin.aclEffectiveUser')}><strong>{u.displayName || u.username}</strong> <span className="muted">@{u.username}</span></td>
                    <td data-label={t('admin.aclEffectiveRights')}>
                      {u.traverseOnly ? <span className="badge">{t('admin.aclTraverse')}</span> : u.rights.length ? rightsLabel(t, u.rights) : <span className="muted">{t('preset.none')}</span>}
                    </td>
                    <td data-label={t('admin.aclEffectiveSource')}>
                      {u.source ? (
                        <span>{t('admin.aclRuleAt', { subject: u.source.subject.name ?? `#${u.source.subject.id}`, path: u.source.path })}{u.source.subject.type === 'group' && <span className="badge">{t('admin.aclGroupBadge')}</span>}</span>
                      ) : isAdmin ? (
                        <span className="muted">{t('admin.aclAdmin')}</span>
                      ) : (
                        <span className="muted">{t('admin.aclNoRule')}</span>
                      )}
                    </td>
                  </tr>
                )
              })}
            </tbody>
          </table>
        </div>
      )}
    </section>
  )
}

function Orphans({ entries, all }: { entries: AclEntry[]; all: AclEntry[] }) {
  const { t } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const { confirm } = useDialogs()
  const [repoint, setRepoint] = useState<AclEntry | null>(null)
  const [target, setTarget] = useState(ROOT)
  if (entries.length === 0) return null
  const full = (list: AclEntry[]) => list.map((e) => ({ path: e.path, subject: { type: e.subject.type, id: e.subject.id }, rights: e.rights }))
  const apply = async (next: AclEntry[], msg: string) => {
    try {
      await api.adminSaveAcl(full(next))
      toast.success(msg)
      await qc.invalidateQueries({ queryKey: ['admin', 'acl'] })
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }
  const del = async (e: AclEntry) => {
    if (!(await confirm({ title: t('common.delete'), message: `${e.path} - ${e.subject.name ?? ''}`, confirmLabel: t('common.delete'), danger: true }))) return
    await apply(all.filter((x) => x.id !== e.id), t('admin.aclDeleted'))
  }
  return (
    <section className="card stack">
      <h3>{t('admin.aclOrphans')}</h3>
      <p className="muted">{t('admin.aclOrphansHint')}</p>
      <ul className="list">
        {entries.map((e) => (
          <li key={e.id} className="share-row">
            <Icon name="warn" size={18} />
            <span className="grow"><code>{e.path}</code> - {e.subject.name ?? `#${e.subject.id}`}</span>
            <span className="badge">{e.rights.length ? rightsLabel(t, e.rights) : t('preset.none')}</span>
            <button className="btn small" onClick={() => { setTarget(ROOT); setRepoint(e) }}>{t('admin.aclRepoint')}</button>
            <button className="btn small danger" onClick={() => void del(e)}>{t('common.delete')}</button>
          </li>
        ))}
      </ul>
      {repoint && (
        <Dialog
          open
          onClose={() => setRepoint(null)}
          title={t('admin.aclRepointTitle')}
          footer={
            <>
              <button className="btn" onClick={() => setRepoint(null)}>{t('common.cancel')}</button>
              <button
                className="btn primary"
                onClick={async () => {
                  const e = repoint
                  setRepoint(null)
                  await apply(all.map((x) => (x.id === e.id ? { ...x, path: target } : x)), t('admin.aclRepointDone'))
                }}
              >
                {t('common.save')}
              </button>
            </>
          }
        >
          <p className="small-text"><code>{repoint.path}</code> {'->'} <strong>{target}</strong></p>
          <div className="picker-list">
            <FolderTree root={ROOT} rootName={t('admin.sharedRoot')} selected={target} onSelect={setTarget} label={t('admin.aclTree')} />
          </div>
        </Dialog>
      )}
    </section>
  )
}
