import { useQuery, useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { api } from '../api/api'
import { errorMessage } from '../api/client'
import type { Group, User } from '../api/types'
import { Dialog } from '../components/Dialog'
import { ErrorState, Spinner } from '../components/common'
import { useI18n } from '../i18n'
import { useDialogs } from '../state/confirm'
import { useToast } from '../state/toast'

/** Multi-select of users (or any id/label list) with a text filter. */
export function UserMultiSelect({ users, value, onChange }: { users: User[]; value: number[]; onChange: (v: number[]) => void }) {
  const { t } = useI18n()
  const [f, setF] = useState('')
  const needle = f.trim().toLowerCase()
  const shown = users.filter((u) => !needle || u.username.includes(needle) || u.displayName.toLowerCase().includes(needle))
  const toggle = (id: number) => onChange(value.includes(id) ? value.filter((x) => x !== id) : [...value, id])
  return (
    <div className="stack">
      {users.length > 8 && <input type="search" aria-label={t('admin.findUsers')} placeholder={t('admin.findUsers')} value={f} onChange={(e) => setF(e.target.value)} />}
      <div className="multi-list" role="group" aria-label={t('admin.members')}>
        {shown.map((u) => (
          <label key={u.id} className="check">
            <input type="checkbox" checked={value.includes(u.id)} onChange={() => toggle(u.id)} />
            <span>{u.displayName || u.username} <span className="muted">@{u.username}</span></span>
          </label>
        ))}
      </div>
    </div>
  )
}

function GroupDialog({ group, users, onClose }: { group: Group | null; users: User[]; onClose: () => void }) {
  const { t } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const [name, setName] = useState(group?.name ?? '')
  const [members, setMembers] = useState<number[]>(group?.members.map((m) => m.id) ?? [])
  const [busy, setBusy] = useState(false)
  const submit = async (e: React.FormEvent) => {
    e.preventDefault()
    setBusy(true)
    try {
      if (group) await api.adminUpdateGroup(group.id, { name: name.trim(), memberIds: members })
      else await api.adminCreateGroup({ name: name.trim(), memberIds: members })
      await qc.invalidateQueries({ queryKey: ['admin'] })
      await qc.invalidateQueries({ queryKey: ['lookup'] })
      toast.success(t('common.saved'))
      onClose()
    } catch (err) {
      toast.error(errorMessage(err))
      setBusy(false)
    }
  }
  return (
    <Dialog open onClose={onClose} title={group ? t('admin.editGroup', { name: group.name }) : t('admin.createGroup')} wide>
      <form className="stack" onSubmit={submit}>
        <label className="field">
          <span>{t('admin.groupName')}</span>
          <input value={name} onChange={(e) => setName(e.target.value)} maxLength={64} required autoFocus />
        </label>
        <h3 className="subhead">{t('admin.members')} ({members.length})</h3>
        <UserMultiSelect users={users} value={members} onChange={setMembers} />
        <div className="row end">
          <button type="button" className="btn" onClick={onClose}>{t('common.cancel')}</button>
          <button className="btn primary" disabled={busy || !name.trim()}>{t('common.save')}</button>
        </div>
      </form>
    </Dialog>
  )
}

export function GroupsTab() {
  const { t, tn } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const { confirm } = useDialogs()
  const groups = useQuery({ queryKey: ['admin', 'groups'], queryFn: api.adminGroups })
  const users = useQuery({ queryKey: ['admin', 'users'], queryFn: api.adminUsers })
  const [editing, setEditing] = useState<Group | 'new' | null>(null)
  if (groups.isLoading || users.isLoading) return <Spinner />
  if (groups.isError || users.isError) return <ErrorState error={groups.error ?? users.error} onRetry={() => { void groups.refetch(); void users.refetch() }} />
  const del = async (g: Group) => {
    if (!(await confirm({ title: t('admin.deleteGroup'), message: t('admin.deleteGroupMsg', { name: g.name }), confirmLabel: t('common.delete'), danger: true }))) return
    try {
      await api.adminDeleteGroup(g.id)
      await qc.invalidateQueries({ queryKey: ['admin'] })
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }
  return (
    <div className="stack">
      <div><button className="btn primary" onClick={() => setEditing('new')}>{t('admin.createGroup')}</button></div>
      <div className="table-wrap">
        <table className="table">
          <thead><tr><th>{t('admin.groupName')}</th><th>{t('admin.members')}</th><th /></tr></thead>
          <tbody>
            {(groups.data ?? []).map((g) => (
              <tr key={g.id}>
                <td data-label={t('admin.groupName')}><strong>{g.name}</strong>{g.builtin && <span className="badge">{t('admin.builtin')}</span>}</td>
                <td data-label={t('admin.members')}>
                  {g.builtin ? (
                    <span className="muted">{t('admin.everyoneNote')}</span>
                  ) : g.members.length === 0 ? (
                    <span className="muted">{t('admin.noMembers')}</span>
                  ) : (
                    <span className="row wrap">
                      <span className="muted">{tn('admin.memberCount', g.memberCount)}:</span>
                      {g.members.map((m) => <span key={m.id} className="chip static">{m.displayName || m.username}</span>)}
                    </span>
                  )}
                </td>
                <td className="actions">
                  {!g.builtin && (
                    <>
                      <button className="btn small" onClick={() => setEditing(g)}>{t('admin.edit')}</button>
                      <button className="btn small danger" onClick={() => void del(g)}>{t('common.delete')}</button>
                    </>
                  )}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      {(groups.data ?? []).filter((g) => !g.builtin).length === 0 && <p className="muted">{t('admin.noGroups')}</p>}
      {editing && <GroupDialog group={editing === 'new' ? null : editing} users={users.data ?? []} onClose={() => setEditing(null)} />}
    </div>
  )
}
