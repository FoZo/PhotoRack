import { QueryClient, QueryClientProvider, useQueryClient } from '@tanstack/react-query'
import { lazy, Suspense, useEffect } from 'react'
import { BrowserRouter, Navigate, Route, Routes, useLocation, useNavigate } from 'react-router-dom'
import { ApiError, errorMessage, setAuthHandlers } from './api/client'
import { EmptyState, Spinner } from './components/common'
import { Shell } from './components/Shell'
import { UploadUiProvider } from './components/UploadUi'
import { I18nProvider, tGlobal, useI18n } from './i18n'
import { EnrollPage, LoginPage } from './pages/Auth'
import { AlbumPage, AlbumsPage } from './pages/Albums'
import { AppPage } from './pages/AppPage'
import { PeoplePage, PersonPage } from './pages/People'
import { FavoritesPage } from './pages/Favorites'
import { FoldersPage } from './pages/Folders'
import { MemoriesPage } from './pages/Memories'
import { PublicLinkPage } from './pages/PublicLink'
import { SearchPage } from './pages/Search'
import { SharedWithMePage } from './pages/Sharing'
import { TimelinePage } from './pages/Timeline'
import { TrashPage } from './pages/Trash'
import { VaultPage } from './pages/VaultPage'
import type { MeResponse } from './api/types'
import { endActing, ME_KEY, useMe } from './state/auth'
import { setColors } from './state/theme'
import { ItemActionsProvider } from './state/itemActions'
import { vaultSession } from './state/vaultSession'
import { VaultProvider } from './state/vaults'
import { DialogProvider } from './state/confirm'
import { LightboxProvider } from './state/lightbox'
import { ToastProvider } from './state/toast'

// route-level code splitting: heavy, rarely used pages load on demand
const AdminPage = lazy(() => import('./pages/Admin').then((m) => ({ default: m.AdminPage })))
const MapPage = lazy(() => import('./pages/MapPage').then((m) => ({ default: m.MapPage })))
const SettingsPage = lazy(() => import('./pages/Settings').then((m) => ({ default: m.SettingsPage })))

function Lazy({ children }: { children: React.ReactNode }) {
  return <Suspense fallback={<Spinner />}>{children}</Suspense>
}

const queryClient = new QueryClient({
  defaultOptions: {
    queries: {
      staleTime: 20_000,
      refetchOnWindowFocus: false,
      retry: (n, err) => !(err instanceof ApiError && err.status < 500) && n < 2,
    },
  },
})

function Handlers() {
  const navigate = useNavigate()
  const qc = useQueryClient()
  const loc = useLocation()
  useEffect(() => {
    setAuthHandlers({
      onUnauthorized: () => {
        if (loc.pathname.startsWith('/s/') || loc.pathname === '/login') return
        if (qc.getQueryData<MeResponse>(ME_KEY)?.actingBy) { // the session as another user ran out
          void endActing().catch(() => navigate('/login', { replace: true }))
          return
        }
        vaultSession.clearAll()
        qc.removeQueries({ predicate: (q) => q.queryKey[0] !== 'formats' })
        navigate(`/login?next=${encodeURIComponent(window.location.pathname + window.location.search)}`, { replace: true })
      },
      onEnrollment: () => {
        if (loc.pathname !== '/enroll') navigate('/enroll', { replace: true })
      },
    })
  }, [navigate, qc, loc.pathname])
  return null
}

function RequireAuth() {
  const me = useMe()
  const theme = me.data?.settings.theme
  useEffect(() => {
    if (theme) setColors(theme)
  }, [theme])
  const loc = useLocation()
  if (me.isLoading) return <Spinner />
  if (me.isError) {
    if (me.error instanceof ApiError && me.error.status === 401) return <Navigate to={`/login?next=${encodeURIComponent(loc.pathname + loc.search)}`} replace />
    return <div className="center-page"><EmptyState icon="warn" title={errorMessage(me.error)}><button className="btn" onClick={() => void me.refetch()}>{tGlobal('common.retry')}</button></EmptyState></div>
  }
  if (me.data?.enrollmentRequired) return <Navigate to="/enroll" replace />
  return (
    <VaultProvider>
      <UploadUiProvider>
        <ItemActionsProvider>
          <Shell />
        </ItemActionsProvider>
      </UploadUiProvider>
    </VaultProvider>
  )
}

function Home() {
  const me = useMe()
  return <Navigate to={me.data?.settings.defaultView === 'folders' ? '/folders' : '/timeline'} replace />
}

function AdminOnly({ children }: { children: React.ReactNode }) {
  const me = useMe()
  return me.data?.user.isAdmin ? <>{children}</> : <Navigate to="/" replace />
}

function NotFound() {
  const { t } = useI18n()
  return <EmptyState icon="warn" title={t('common.notFound')} text={t('common.notFoundText')} />
}

function LoginGate() {
  const me = useMe()
  if (me.data && !me.data.enrollmentRequired) return <Navigate to="/" replace />
  return <LoginPage />
}

export function App() {
  return (
    <QueryClientProvider client={queryClient}>
      <I18nProvider>
        <ToastProvider>
          <BrowserRouter>
            <DialogProvider>
              <LightboxProvider>
                <Handlers />
                <Routes>
                  <Route path="/login" element={<LoginGate />} />
                  <Route path="/enroll" element={<EnrollPage />} />
                  <Route path="/s/:token" element={<PublicLinkPage />} />
                  <Route path="/app" element={<AppPage />} />
                  <Route element={<RequireAuth />}>
                    <Route index element={<Home />} />
                    <Route path="/timeline" element={<TimelinePage />} />
                    <Route path="/folders" element={<FoldersPage />} />
                    <Route path="/vault/:id/*" element={<VaultPage />} />
                    <Route path="/albums" element={<AlbumsPage />} />
                    <Route path="/albums/:id" element={<AlbumPage />} />
                    <Route path="/people" element={<PeoplePage />} />
                    <Route path="/people/:id" element={<PersonPage />} />
                    <Route path="/favorites" element={<FavoritesPage />} />
                    <Route path="/memories" element={<MemoriesPage />} />
                    <Route path="/map" element={<Lazy><MapPage /></Lazy>} />
                    <Route path="/shared" element={<SharedWithMePage />} />
                    <Route path="/trash" element={<TrashPage />} />
                    <Route path="/search" element={<SearchPage />} />
                    <Route path="/settings" element={<Lazy><SettingsPage /></Lazy>} />
                    <Route path="/admin" element={<AdminOnly><Lazy><AdminPage /></Lazy></AdminOnly>} />
                    <Route path="*" element={<NotFound />} />
                  </Route>
                </Routes>
              </LightboxProvider>
            </DialogProvider>
          </BrowserRouter>
        </ToastProvider>
      </I18nProvider>
    </QueryClientProvider>
  )
}
