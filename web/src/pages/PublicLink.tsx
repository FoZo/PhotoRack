import { useInfiniteQuery, useQuery, useQueryClient } from '@tanstack/react-query'
import { useMemo, useState } from 'react'
import { useParams, useSearchParams } from 'react-router-dom'
import { api, publicUrls } from '../api/api'
import { ApiError, errorMessage } from '../api/client'
import { EmptyState, ErrorState, Spinner } from '../components/common'
import { Icon } from '../components/Icon'
import { MediaSections } from '../components/MediaSections'
import { arrowNavigate } from '../lib/gridnav'
import { useI18n } from '../i18n'
import { startDownload } from '../lib/clipboard'
import { useToast } from '../state/toast'
import { useTheme } from '../state/theme'

const PAGE = 200

export function PublicLinkPage() {
  const { token = '' } = useParams()
  const { t, tn, lang, setLang } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const theme = useTheme()
  const [params, setParams] = useSearchParams()
  const path = params.get('p') || '/'
  const [password, setPassword] = useState('')
  const [pwError, setPwError] = useState('')
  const urls = useMemo(() => publicUrls(token), [token])

  const info = useQuery({ queryKey: ['public', token, 'info'], queryFn: () => api.publicInfo(token), retry: false })
  const unlocked = info.data && (!info.data.requiresPassword || info.data.browse !== undefined)
  const browse = useInfiniteQuery({
    queryKey: ['public', token, 'browse', path],
    queryFn: ({ pageParam }) => api.publicBrowse(token, path, pageParam, PAGE),
    initialPageParam: 0,
    enabled: Boolean(unlocked),
    retry: false,
    getNextPageParam: (last, all) => {
      const n = all.reduce((c, p) => c + p.media.length, 0)
      return n < last.total ? n : undefined
    },
  })
  const first = browse.data?.pages[0]
  const media = useMemo(() => browse.data?.pages.flatMap((p) => p.media) ?? [], [browse.data])
  const allow = info.data?.allowDownload ?? false

  const unlock = async (e: React.FormEvent) => {
    e.preventDefault()
    setPwError('')
    try {
      await api.publicUnlock(token, password)
      await qc.invalidateQueries({ queryKey: ['public', token] })
    } catch (err) {
      setPwError(err instanceof ApiError && err.status === 429 ? t('auth.tooMany', { s: err.retryAfter ?? 60 }) : t('public.wrongPassword'))
    }
  }

  const zip = async () => {
    try {
      startDownload((await api.publicDownload(token, [path])).url)
    } catch (err) {
      toast.error(errorMessage(err))
    }
  }

  const nav = (p: string) => setParams(p === '/' ? {} : { p })
  const thumbOf = (f: { coverId: number | null; coverThumbVersion: string | null }) =>
    f.coverId ? urls.thumb({ id: f.coverId, thumbVersion: f.coverThumbVersion ?? '' }, 'sm') : null

  let body
  if (info.isLoading) body = <Spinner />
  else if (info.isError) {
    const gone = info.error instanceof ApiError && (info.error.status === 404 || info.error.status === 410)
    body = gone ? <EmptyState icon="link" title={t('public.notFound')} text={t('public.notFoundText')} /> : <ErrorState error={info.error} onRetry={() => void info.refetch()} />
  } else if (!unlocked) {
    body = (
      <form className="card stack public-lock" onSubmit={unlock}>
        <Icon name="lock" size={28} />
        <h2>{info.data?.name}</h2>
        <p className="muted">{t('public.protected')}</p>
        <label className="field"><span>{t('common.password')}</span><input type="password" value={password} onChange={(e) => setPassword(e.target.value)} autoFocus required /></label>
        {pwError && <p className="form-error" role="alert">{pwError}</p>}
        <button className="btn primary">{t('public.unlock')}</button>
      </form>
    )
  } else if (browse.isLoading) body = <Spinner />
  else if (browse.isError) body = <ErrorState error={browse.error} onRetry={() => void browse.refetch()} />
  else {
    body = (
      <MediaSections
        sections={[{ key: 'pub', level: 'plain', items: media, count: media.length }]}
        urls={urls}
        readOnly
        lightbox={{ allowDownload: allow }}
        loadMore={async (offset) => (await api.publicBrowse(token, path, offset, PAGE)).media}
        onEndReached={() => browse.hasNextPage && !browse.isFetchingNextPage && void browse.fetchNextPage()}
        header={
          <div className="folder-head">
            <nav className="crumbs" aria-label={t('folders.breadcrumbs')}>
              <button className="crumb" onClick={() => nav('/')}>{info.data?.name}</button>
              {(first?.breadcrumbs ?? []).filter((b) => b.path !== '/').map((b, i, a) => (
                <span key={b.path} className="crumb-wrap">
                  <Icon name="right" size={14} />
                  {i === a.length - 1 ? <span className="crumb current">{b.name}</span> : <button className="crumb" onClick={() => nav(b.path)}>{b.name}</button>}
                </span>
              ))}
            </nav>
            {first && first.folders.length > 0 && (
              <div className="folder-grid" onKeyDown={(e) => arrowNavigate(e, '.folder-link')}>
                {first.folders.map((f) => (
                  <div key={f.path} className="folder-card">
                    <button className="folder-link" onClick={() => nav(f.path)} aria-label={f.name}>
                      <div className="folder-cover">{thumbOf(f) ? <img src={thumbOf(f)!} alt="" loading="lazy" /> : <Icon name="folder" size={40} />}</div>
                      <div className="folder-meta"><strong>{f.name}</strong><span className="muted small-text">{tn('items', f.itemCount)}</span></div>
                    </button>
                  </div>
                ))}
              </div>
            )}
          </div>
        }
        empty={<EmptyState icon="folder" title={t('folders.emptyTitle')} />}
      />
    )
  }

  return (
    <div className="public-page">
      <header className="public-bar">
        <span className="brand"><img className="brand-logo" src="/logo.svg" alt="" width={24} height={24} /> {t('app.name')}</span>
        <strong className="grow public-title">{info.data?.name}</strong>
        {unlocked && allow && <button className="btn small" onClick={() => void zip()}><Icon name="download" size={16} /> {t('public.downloadAll')}</button>}
        <button className="btn small ghost" onClick={() => setLang(lang === 'bg' ? 'en' : 'bg')}>{lang === 'bg' ? 'EN' : 'BG'}</button>
        <button className="icon-btn" onClick={theme.toggle} aria-label={t('theme.toggle')}><Icon name={theme.appearance === 'dark' ? 'moon' : 'sun'} /></button>
      </header>
      <div className="public-body">{body}</div>
    </div>
  )
}
