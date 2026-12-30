import { useQueryClient } from '@tanstack/react-query'
import { useEffect, useRef, useState } from 'react'
import { Link, NavLink, Outlet, useLocation, useNavigate, useSearchParams } from 'react-router-dom'
import { api } from '../api/api'
import { useI18n, type TKey } from '../i18n'
import { endActing, ME_KEY, useMe } from '../state/auth'
import { useFeatures } from '../state/features'
import { useStorageAlert, useUpdateState } from '../state/updates'
import { errorMessage } from '../api/client'
import { useToast } from '../state/toast'
import { useCompactNav } from '../state/layout'
import { useRefreshAll } from '../state/refresh'
import { vaultSession } from '../state/vaultSession'
import { selection } from '../state/selection'
import { useTheme } from '../state/theme'
import { Icon, type IconName } from './Icon'
import { Bell } from './Bell'
import { Menu } from './Menu'
import { LanguageSelect } from './LanguageSelect'
import { DragLayer } from './DragLayer'
import { SelectionBar } from './SelectionBar'
import { UploadPanel, useUploadUi } from './UploadUi'

const NAV: { to: string; icon: IconName; label: TKey; admin?: boolean; faces?: boolean }[] = [
  { to: '/timeline', icon: 'timeline', label: 'nav.timeline' },
  { to: '/folders', icon: 'folder', label: 'nav.folders' },
  { to: '/albums', icon: 'box', label: 'nav.albums' },
  { to: '/people', icon: 'user', label: 'nav.people', faces: true },
  { to: '/favorites', icon: 'heart', label: 'nav.favorites' },
  { to: '/memories', icon: 'clock', label: 'nav.memories' },
  { to: '/map', icon: 'map', label: 'nav.map' },
  { to: '/shared', icon: 'users', label: 'nav.shared' },
  { to: '/trash', icon: 'trash', label: 'nav.trash' },
  { to: '/settings', icon: 'settings', label: 'nav.settings' },
  { to: '/admin', icon: 'shield', label: 'nav.admin', admin: true },
]

export function Shell() {
  const { t, lang, setLang } = useI18n()
  const me = useMe()
  const qc = useQueryClient()
  const navigate = useNavigate()
  const loc = useLocation()
  const [params] = useSearchParams()
  const refresh = useRefreshAll()
  const theme = useTheme()
  const upload = useUploadUi()
  const toast = useToast()
  const features = useFeatures()
  const upd = useUpdateState()
  const stor = useStorageAlert()
  const storBad = stor.data && (stor.data.safeMode.active || stor.data.scanGuard)
  const [drawer, setDrawer] = useState(false)
  const nav = useCompactNav(me.data?.user.id)
  const [query, setQuery] = useState('')
  const synced = useRef<number | null>(null)

  // adopt the language stored in the user's settings once per login
  useEffect(() => {
    const u = me.data
    if (u && synced.current !== u.user.id) {
      synced.current = u.user.id
      if (u.settings.language && u.settings.language !== lang) setLang(u.settings.language)
      // A new account has no language yet: keep the one this browser shows (the server names places in it).
      else if (!u.settings.language && !u.actingBy) void api.saveSettings({ language: lang }).catch(() => undefined)
    }
  }, [me.data, lang, setLang])

  // The built-in folders are named by the server in the language on screen.
  const listedIn = useRef(lang)
  useEffect(() => {
    if (listedIn.current === lang) return
    listedIn.current = lang
    void qc.invalidateQueries({ queryKey: ['browse'] })
  }, [lang, qc])

  // Live updates over SSE. Browsers allow only ~6 HTTP/1.1 connections per host, and an open stream
  // in every background tab or frozen (bfcache) page would starve all other requests, so the stream
  // is only kept open while the page is visible.
  useEffect(() => {
    let es: EventSource | null = null
    let timer: ReturnType<typeof setTimeout> | null = null
    const open = () => {
      if (es || document.visibilityState === 'hidden') return
      es = new EventSource('/api/v1/events')
      es.addEventListener('change', () => {
        if (timer) clearTimeout(timer)
        timer = setTimeout(() => void refresh(), 600)
      })
    }
    const close = () => {
      es?.close()
      es = null
    }
    const onVisibility = () => {
      if (document.visibilityState === 'hidden') close()
      else {
        const wasClosed = !es
        open()
        if (wasClosed) void refresh()
      }
    }
    open()
    document.addEventListener('visibilitychange', onVisibility)
    window.addEventListener('pagehide', close)
    window.addEventListener('pageshow', onVisibility)
    return () => {
      if (timer) clearTimeout(timer)
      document.removeEventListener('visibilitychange', onVisibility)
      window.removeEventListener('pagehide', close)
      window.removeEventListener('pageshow', onVisibility)
      close()
    }
  }, [refresh])

  useEffect(() => {
    setDrawer(false)
    selection.clear()
  }, [loc.pathname, loc.search])

  // "[" collapses / expands the sidebar (not while typing, not inside dialogs or the viewer)
  const toggleNav = nav.toggle
  useEffect(() => {
    const h = (e: KeyboardEvent) => {
      if (e.key !== '[' || e.ctrlKey || e.metaKey || e.altKey) return
      const el = e.target as HTMLElement | null
      if (el?.tagName === 'INPUT' || el?.tagName === 'TEXTAREA' || el?.tagName === 'SELECT' || el?.isContentEditable) return
      if (document.querySelector('.lightbox, dialog[open]')) return
      e.preventDefault()
      toggleNav()
    }
    window.addEventListener('keydown', h)
    return () => window.removeEventListener('keydown', h)
  }, [toggleNav])

  useEffect(() => {
    if (loc.pathname === '/search') setQuery(params.get('q') ?? '')
  }, [loc.pathname, params])

  const user = me.data?.user
  const logout = async () => {
    try {
      await api.logout()
    } finally {
      vaultSession.clearAll()
      qc.clear()
      navigate('/login', { replace: true })
    }
  }
  void ME_KEY

  return (
    <div className="shell">
      <a className="skip-link" href="#main">{t('shell.skip')}</a>
      {drawer && <div className="scrim" onClick={() => setDrawer(false)} />}
      <aside className={`sidebar${drawer ? ' open' : ''}${nav.compact ? ' compact' : ''}`} aria-label={t('shell.navigation')}>
        <div className="brand"><img className="brand-logo" src="/logo.svg" alt="" width={26} height={26} /> <span className="brand-name">{t('app.name')}</span></div>
        <nav>
          {NAV.filter((n) => (!n.admin || user?.isAdmin) && (!n.faces || features.faces)).map((n) => (
            <NavLink key={n.to} to={n.to} className={({ isActive }) => `nav-link${isActive ? ' active' : ''}`} data-tip={t(n.label)} aria-label={nav.compact ? t(n.label) : undefined}>
              <Icon name={n.icon} /> <span className="nav-text">{t(n.label)}</span>
              {n.admin && (upd.available || storBad) && <span className={`nav-badge${storBad ? ' danger' : ''}`} title={storBad ? t('stor.level.error') : t('upd.badge')} aria-label={storBad ? t('stor.level.error') : t('upd.badge')} />}
            </NavLink>
          ))}
        </nav>
        <div className="sidebar-foot">
          {user && <span className="muted small-text nav-user">{user.displayName || user.username}</span>}
          <button className="icon-btn rail-toggle" onClick={nav.toggle} aria-pressed={nav.compact} aria-label={nav.compact ? t('shell.expandNav') : t('shell.collapseNav')} title={`${nav.compact ? t('shell.expandNav') : t('shell.collapseNav')} ([)`}>
            <Icon name="sidebar" />
          </button>
        </div>
      </aside>
      <div className="content">
        <header className="topbar">
          <button className="icon-btn menu-btn" onClick={() => setDrawer(true)} aria-label={t('shell.openMenu')}><Icon name="menu" /></button>
          <form
            className="search-box"
            role="search"
            onSubmit={(e) => {
              e.preventDefault()
              navigate(`/search?q=${encodeURIComponent(query.trim())}`)
            }}
          >
            <Icon name="search" size={18} />
            <input value={query} onChange={(e) => setQuery(e.target.value)} placeholder={t('shell.searchPlaceholder')} aria-label={t('common.search')} />
          </form>
          <Menu
            label={t('upload.button')}
            trigger={<><Icon name="upload" /><span className="btn-label">{t('upload.button')}</span></>}
            items={[
              { label: t('upload.files'), icon: 'upload', onClick: () => upload.pickFiles() },
              { label: t('upload.folderButton'), icon: 'folderPlus', onClick: () => upload.pickFolder() },
            ]}
          />
          <Bell />
          <LanguageSelect />
          <button className="icon-btn" onClick={theme.toggle} aria-label={t('theme.toggle')} title={t(`theme.${theme.mode}`)}>
            <Icon name={theme.appearance === 'dark' ? 'moon' : 'sun'} />
          </button>
          <Menu label={t('shell.account')} trigger={<Icon name="user" />} items={[
            { label: t('nav.settings'), icon: 'settings', onClick: () => navigate('/settings') },
            { label: t('nav.getApp'), icon: 'download', onClick: () => navigate('/app') },
            { label: t('shell.logout'), icon: 'logout', onClick: () => void logout() },
          ]} />
          <SelectionBar />
        </header>
        <main id="main" className="main" tabIndex={-1}>
          {me.data?.actingBy && user && (
            <div className="banner warn system-banner acting-banner" role="status"><Icon name="user" size={18} /><div className="grow"><strong>{t('acting.banner', { name: user.displayName || user.username })}</strong></div>
              <button className="btn small primary" onClick={() => void endActing().catch((e) => toast.error(errorMessage(e)))}>{t('acting.back')}</button></div>
          )}
          {stor.data?.safeMode.active && (
            <div className="banner danger system-banner" role="alert"><div className="grow"><strong>{t('stor.banner.unavailable')}</strong></div>
              <Link className="btn small" to="/admin?tab=storage">{t('stor.banner.open')}</Link></div>
          )}
          {stor.data?.scanGuard && !stor.data.safeMode.active && (
            <div className="banner warn system-banner" role="alert"><div className="grow"><strong>{t('stor.banner.guard', { pct: stor.data.scanGuard.percent })}</strong></div>
              <Link className="btn small" to="/admin?tab=storage">{t('stor.banner.open')}</Link></div>
          )}
          <Outlet />
        </main>
      </div>
      <UploadPanel />
      <DragLayer />
    </div>
  )
}
