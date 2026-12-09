import { useQuery } from '@tanstack/react-query'
import { useState } from 'react'
import { Link } from 'react-router-dom'
import { api } from '../api/api'
import { EmptyState, ErrorState, PageBar, Spinner } from '../components/common'
import { Icon } from '../components/Icon'
import { LinkEditor, ShareRow } from '../components/ShareDialog'
import { rightsLabel } from '../components/RightsEditor'
import { objToRights } from '../lib/rights'
import { useI18n } from '../i18n'

export function SharedWithMePage() {
  const { t } = useI18n()
  const [tab, setTab] = useState<'received' | 'mine'>('received')
  return (
    <div className="page scroll">
      <PageBar title={t('nav.shared')} />
      <div className="tabs" role="tablist">
        <button role="tab" aria-selected={tab === 'received'} className={tab === 'received' ? 'active' : ''} onClick={() => setTab('received')}>{t('sharing.received')}</button>
        <button role="tab" aria-selected={tab === 'mine'} className={tab === 'mine' ? 'active' : ''} onClick={() => setTab('mine')}>{t('sharing.mine')}</button>
      </div>
      {tab === 'received' ? <Received /> : <Mine />}
    </div>
  )
}

function Received() {
  const { t } = useI18n()
  const q = useQuery({ queryKey: ['received'], queryFn: api.receivedShares })
  if (q.isLoading) return <Spinner />
  if (q.isError) return <ErrorState error={q.error} onRetry={() => void q.refetch()} />
  if (!q.data?.length) return <EmptyState icon="users" title={t('sharing.noneReceived')} text={t('sharing.noneReceivedText')} />
  return (
    <ul className="list cards pad-x">
      {q.data.map((s) => (
        <li key={s.id}>
          <Link className="list-btn" to={`/folders?path=${encodeURIComponent(s.path)}`}>
            <Icon name="folder" size={22} />
            <span className="grow">
              <strong>{s.name}</strong>
              <br />
              <span className="muted small-text">
                {t('sharing.from', { user: s.owner.displayName || s.owner.username })}
                {s.viaGroup && ` - ${t('sharing.viaGroup', { group: s.viaGroup.name })}`}
              </span>
            </span>
            <span className="badge">{rightsLabel(t, objToRights(s.rights), false)}</span>
          </Link>
        </li>
      ))}
    </ul>
  )
}

function Mine() {
  const { t } = useI18n()
  const shares = useQuery({ queryKey: ['shares'], queryFn: api.shares })
  const links = useQuery({ queryKey: ['links'], queryFn: api.links })
  const albums = useQuery({ queryKey: ['albums', 'all'], queryFn: () => api.albums('all') })
  if (shares.isLoading || links.isLoading) return <Spinner />
  if (shares.isError) return <ErrorState error={shares.error} onRetry={() => void shares.refetch()} />
  if (links.isError) return <ErrorState error={links.error} onRetry={() => void links.refetch()} />
  const s = shares.data ?? []
  const l = links.data ?? []
  if (!s.length && !l.length) return <EmptyState icon="share" title={t('sharing.noneMine')} text={t('sharing.noneMineText')} />
  return (
    <div className="pad-x stack">
      <h2 className="subhead">{t('sharing.withPeople')}</h2>
      {s.length ? <ul className="list bordered">{s.map((x) => <ShareRow key={x.id} share={x} showPath />)}</ul> : <p className="muted">{t('share.nobody')}</p>}
      <h2 className="subhead">{t('sharing.publicLinks')}</h2>
      {l.length ? l.map((x) => <LinkEditor key={x.id} link={x} showPath albumLabel={`${t('albums.link')}: ${albums.data?.find((a) => a.id === x.albumId)?.name ?? '#' + x.albumId}`} />) : <p className="muted">{t('share.noLinks')}</p>}
    </div>
  )
}
