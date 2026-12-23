import { useQuery, useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { api } from '../api/api'
import type { InboxItem } from '../api/types'
import { useI18n } from '../i18n'
import { Dialog } from './Dialog'
import { Icon } from './Icon'
import { Spinner } from './common'

/** The bell in the top bar: the user's notifications (shares, new people, photos added, links opened). */
export function Bell() {
  const { t, dateTime } = useI18n()
  const qc = useQueryClient()
  const navigate = useNavigate()
  const [open, setOpen] = useState(false)
  // The count is cheap and refreshed by the live updates too; the list only while it is shown.
  const count = useQuery({ queryKey: ['inbox', 'unread'], queryFn: api.inboxUnread, refetchInterval: 120_000 })
  const list = useQuery({ queryKey: ['inbox', 'list'], queryFn: () => api.inbox(), enabled: open })
  const unread = count.data?.unread ?? 0
  const reload = () => qc.invalidateQueries({ queryKey: ['inbox'] })

  const text = (it: InboxItem): string => {
    const d = it.data
    switch (it.kind) {
      case 'share':
        return t('inbox.share', { by: String(d.by ?? ''), name: String(d.name ?? '') })
      case 'album_share':
        return t('inbox.albumShare', { by: String(d.by ?? ''), name: String(d.name ?? '') })
      case 'new_people':
        return t('inbox.newPeople')
      case 'shared_add':
        return t('inbox.sharedAdd', { by: String(d.by ?? ''), name: String(d.name ?? '') })
      case 'link_opened':
        return t('inbox.linkOpened', { name: String(d.name ?? '') })
      case 'backup_failed':
        return t('inbox.backupFailed', { name: String(d.name ?? '') })
      default:
        return it.kind
    }
  }
  const target = (it: InboxItem): string => {
    const d = it.data
    switch (it.kind) {
      case 'album_share':
        return `/albums/${Number(d.albumId)}`
      case 'new_people':
        return '/people'
      case 'backup_failed':
        return '/admin?tab=backups'
      case 'shared_add':
        return `/folders?path=${encodeURIComponent('/' + String(d.path ?? 'shared'))}`
      default:
        return '/shared'
    }
  }
  const go = async (it: InboxItem) => {
    setOpen(false)
    if (!it.read) await api.inboxRead({ ids: [it.id] }).catch(() => undefined)
    void reload()
    navigate(target(it))
  }
  const readAll = async () => {
    await api.inboxRead({ all: true }).catch(() => undefined)
    void reload()
  }
  const clear = async () => {
    await api.inboxClear().catch(() => undefined)
    void reload()
  }

  return (
    <>
      <button className="icon-btn bell-btn" onClick={() => setOpen(true)} aria-label={unread ? `${t('inbox.title')} (${unread})` : t('inbox.title')} title={t('inbox.title')}>
        <Icon name="bell" />
        {unread > 0 && <span className="bell-badge">{unread > 99 ? '99+' : unread}</span>}
      </button>
      {open && (
        <Dialog
          open
          onClose={() => setOpen(false)}
          title={t('inbox.title')}
          footer={
            <>
              <button className="btn" disabled={!list.data?.items.length} onClick={() => void clear()}>{t('inbox.clear')}</button>
              <span className="grow" />
              <button className="btn primary" disabled={!unread} onClick={() => void readAll()}>{t('inbox.markAll')}</button>
            </>
          }
        >
          {list.isLoading ? (
            <Spinner />
          ) : !list.data?.items.length ? (
            <p className="muted">{t('inbox.empty')}</p>
          ) : (
            <ul className="list inbox-list">
              {list.data.items.map((it) => (
                <li key={it.id} className={it.read ? 'read' : 'unread'}>
                  <button className="list-btn" onClick={() => void go(it)}>
                    <span className="grow">
                      <span className="inbox-text">{text(it)}</span>
                      <span className="muted small-text">{dateTime(it.updatedAt)}</span>
                    </span>
                    {it.count > 1 && <span className="badge">{it.count}</span>}
                  </button>
                </li>
              ))}
            </ul>
          )}
        </Dialog>
      )}
    </>
  )
}
