import { useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { Link, useNavigate, useSearchParams } from 'react-router-dom'
import { api } from '../api/api'
import { ApiError, errorMessage } from '../api/client'
import type { LoginResponse } from '../api/types'
import { Icon } from '../components/Icon'
import { TotpSetup } from '../components/TotpSetup'
import { useI18n } from '../i18n'
import { ME_KEY, useMe } from '../state/auth'
import { useTheme } from '../state/theme'

function AuthFrame({ children, title }: { children: React.ReactNode; title: string }) {
  const { t, lang, setLang } = useI18n()
  const theme = useTheme()
  return (
    <div className="auth-page">
      <div className="auth-art" aria-hidden="true">
        <div className="auth-brand"><Icon name="folder" size={28} /> {t('app.name')}</div>
        <p>{t('auth.tagline')}</p>
      </div>
      <main className="auth-card">
        <div className="auth-tools">
          <button className="btn small ghost" onClick={() => setLang(lang === 'bg' ? 'en' : 'bg')} aria-label={t('settings.language')}>
            <Icon name="globe" size={16} /> {lang === 'bg' ? 'English' : 'Български'}
          </button>
          <button className="icon-btn" onClick={theme.cycle} aria-label={t('theme.toggle')} title={t(`theme.${theme.mode}`)}>
            <Icon name={theme.mode === 'dark' ? 'moon' : 'sun'} />
          </button>
        </div>
        <h1>{title}</h1>
        {children}
      </main>
    </div>
  )
}

export function LoginPage() {
  const { t } = useI18n()
  const navigate = useNavigate()
  const [params] = useSearchParams()
  const qc = useQueryClient()
  const [username, setUsername] = useState('')
  const [password, setPassword] = useState('')
  const [mfaToken, setMfaToken] = useState<string | null>(null)
  const [code, setCode] = useState('')
  const [error, setError] = useState('')
  const [busy, setBusy] = useState(false)

  const finish = async (r: LoginResponse) => {
    await qc.invalidateQueries({ queryKey: ME_KEY })
    if (r.enrollmentRequired) navigate('/enroll', { replace: true })
    else {
      const next = params.get('next')
      navigate(next && next.startsWith('/') && !next.startsWith('//') ? next : '/', { replace: true })
    }
  }

  const fail = (e: unknown) => {
    if (e instanceof ApiError) {
      if (e.status === 429) setError(t('auth.tooMany', { s: e.retryAfter ?? 60 }))
      else if (e.status === 401 || e.status === 403) setError(mfaToken ? t('auth.badCode') : t('auth.badCredentials'))
      else setError(errorMessage(e))
    } else setError(t('common.offline'))
  }

  const submit = async (e: React.FormEvent) => {
    e.preventDefault()
    setBusy(true)
    setError('')
    try {
      if (mfaToken) await finish(await api.loginTotp(mfaToken, code.trim()))
      else {
        const r = await api.login(username.trim(), password)
        if (r.mfaRequired && r.mfaToken) {
          setMfaToken(r.mfaToken)
          setCode('')
        } else await finish(r)
      }
    } catch (err) {
      fail(err)
    } finally {
      setBusy(false)
    }
  }

  return (
    <AuthFrame title={mfaToken ? t('auth.twoFactor') : t('auth.signIn')}>
      <form className="stack" onSubmit={submit}>
        {!mfaToken ? (
          <>
            <label className="field">
              <span>{t('common.username')}</span>
              <input value={username} onChange={(e) => setUsername(e.target.value)} autoComplete="username" autoCapitalize="none" spellCheck={false} required autoFocus />
            </label>
            <label className="field">
              <span>{t('common.password')}</span>
              <input type="password" value={password} onChange={(e) => setPassword(e.target.value)} autoComplete="current-password" required />
            </label>
          </>
        ) : (
          <>
            <p className="muted">{t('auth.codeHint')}</p>
            <label className="field">
              <span>{t('auth.codeLabel')}</span>
              <input value={code} onChange={(e) => setCode(e.target.value)} autoComplete="one-time-code" inputMode="text" autoCapitalize="none" spellCheck={false} required autoFocus />
            </label>
          </>
        )}
        {error && <p className="form-error" role="alert">{error}</p>}
        <button className="btn primary wide" disabled={busy}>{busy ? t('common.loading') : mfaToken ? t('auth.verify') : t('auth.signIn')}</button>
        {mfaToken && (
          <button type="button" className="btn ghost" onClick={() => { setMfaToken(null); setError('') }}>{t('common.back')}</button>
        )}
        {!mfaToken && (
          <Link className="btn ghost" to="/app"><Icon name="download" size={16} /> {t('nav.getApp')}</Link>
        )}
      </form>
    </AuthFrame>
  )
}

export function EnrollPage() {
  const { t } = useI18n()
  const navigate = useNavigate()
  const qc = useQueryClient()
  const me = useMe()
  return (
    <AuthFrame title={t('auth.enrollTitle')}>
      <p className="muted">{t('auth.enrollText')}</p>
      {me.isError ? (
        <p className="form-error">{t('auth.sessionExpired')}</p>
      ) : (
        <TotpSetup
          onDone={async () => {
            await qc.invalidateQueries({ queryKey: ME_KEY })
            navigate('/', { replace: true })
          }}
        />
      )}
    </AuthFrame>
  )
}
