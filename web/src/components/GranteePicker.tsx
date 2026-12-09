import { useQuery } from '@tanstack/react-query'
import { useEffect, useState } from 'react'
import { api } from '../api/api'
import type { GroupRef, UserRef } from '../api/types'
import { useI18n } from '../i18n'
import { Icon } from './Icon'

export type Grantee = { type: 'user'; user: UserRef } | { type: 'group'; group: GroupRef }

export function granteeName(u: UserRef): string {
  return u.displayName || u.username
}

interface Props {
  onPick: (g: Grantee) => void
  isTaken?: (g: Grantee) => boolean
  busy?: boolean
  /** Hide the group results (user-only contexts). */
  usersOnly?: boolean
}

/** Searches users (min. 2 letters) and groups (all, filtered locally) for share dialogs. */
export function GranteePicker({ onPick, isTaken, busy, usersOnly }: Props) {
  const { t } = useI18n()
  const [q, setQ] = useState('')
  const [debounced, setDebounced] = useState('')
  useEffect(() => {
    const h = setTimeout(() => setDebounced(q.trim()), 250)
    return () => clearTimeout(h)
  }, [q])
  const users = useQuery({
    queryKey: ['lookup', 'users', debounced],
    queryFn: () => api.lookupUsers(debounced),
    enabled: debounced.length >= 2,
  })
  const groups = useQuery({ queryKey: ['lookup', 'groups'], queryFn: () => api.lookupGroups(''), enabled: !usersOnly, staleTime: 30_000 })
  const needle = q.trim().toLowerCase()
  const groupHits = usersOnly || !needle ? [] : (groups.data ?? []).filter((g) => g.name.toLowerCase().includes(needle))
  const userHits = debounced.length >= 2 && debounced === q.trim() ? users.data ?? [] : []
  const all: Grantee[] = [
    ...groupHits.map((group) => ({ type: 'group' as const, group })),
    ...userHits.map((user) => ({ type: 'user' as const, user })),
  ].filter((g) => !isTaken?.(g))
  return (
    <div className="stack">
      <label className="field">
        <span>{usersOnly ? t('share.findUser') : t('share.findGrantee')}</span>
        <input value={q} onChange={(e) => setQ(e.target.value)} placeholder={t('share.findUserHint')} autoComplete="off" />
      </label>
      {all.length > 0 && (
        <ul className="list bordered">
          {all.map((g) => (
            <li key={`${g.type}${g.type === 'user' ? g.user.id : g.group.id}`}>
              <Icon name={g.type === 'group' ? 'users' : 'user'} size={18} />
              <span className="grow">
                {g.type === 'user' ? granteeName(g.user) : g.group.name}
                {g.type === 'user' ? <span className="muted"> @{g.user.username}</span> : <span className="badge">{t('share.group')}</span>}
              </span>
              <button className="btn small primary" disabled={busy} onClick={() => { onPick(g); setQ('') }}>
                {t('share.add')}
              </button>
            </li>
          ))}
        </ul>
      )}
      {needle.length >= 2 && all.length === 0 && !users.isFetching && debounced === needle && <p className="muted">{t('share.noUsers')}</p>}
    </div>
  )
}
