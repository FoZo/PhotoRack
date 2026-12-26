import { useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { Link, useNavigate, useSearchParams } from 'react-router-dom'
import { api, loginPictureUrl } from '../api/api'
import { ApiError, errorMessage } from '../api/client'
import type { LoginResponse, PowChallenge } from '../api/types'
import { Icon } from '../components/Icon'
import { LanguageSelect } from '../components/LanguageSelect'
import { TwoStepSetup } from '../components/TotpSetup'
import { useI18n } from '../i18n'
import { artVars } from '../lib/palette'
import { solvePow } from '../lib/pow'
import { getPasskey, passkeyCancelled, passkeysUsable } from '../lib/webauthn'
import { ME_KEY, useMe } from '../state/auth'
import { useMetaInfo } from '../state/features'
import { useTheme } from '../state/theme'

type Print = { x: number; w: number; h: number; tone?: 'mist' | 'paper' | 'photo'; o?: number; lean?: number }

// Two shelves of prints, drawn in the language of the logo (docs/brand/mark.svg). They run along the
// whole page; what does not fit on the right is cut off.
const SHELVES: { y: number; prints: Print[] }[] = [
  {
    y: 190,
    prints: [
      { x: 24, w: 54, h: 150, o: 0.16 },
      { x: 86, w: 42, h: 118, tone: 'mist', o: 0.55 },
      { x: 138, w: 118, h: 156, tone: 'photo' },
      { x: 268, w: 40, h: 104, o: 0.3 },
      { x: 316, w: 44, h: 134, o: 0.14 },
      { x: 376, w: 46, h: 128, tone: 'mist', o: 0.35, lean: 9 },
      { x: 452, w: 124, h: 92, tone: 'photo' },
      { x: 604, w: 44, h: 140, o: 0.2 },
      { x: 656, w: 44, h: 112, tone: 'mist', o: 0.45 },
      { x: 712, w: 104, h: 148, tone: 'photo' },
      { x: 832, w: 48, h: 120, o: 0.14 },
      { x: 892, w: 46, h: 136, tone: 'mist', o: 0.3, lean: 8 },
      { x: 968, w: 130, h: 98, tone: 'photo' },
      { x: 1116, w: 44, h: 146, o: 0.22 },
      { x: 1170, w: 44, h: 110, tone: 'mist', o: 0.5 },
      { x: 1228, w: 112, h: 152, tone: 'photo' },
      { x: 1354, w: 48, h: 128, o: 0.16 },
    ],
  },
  {
    y: 404,
    prints: [
      { x: 16, w: 150, h: 112, tone: 'photo' },
      { x: 180, w: 46, h: 164, o: 0.22 },
      { x: 234, w: 46, h: 140, tone: 'mist', o: 0.5 },
      { x: 288, w: 46, h: 176, o: 0.12 },
      { x: 346, w: 96, h: 124, o: 0.3 },
      { x: 456, w: 104, h: 160, tone: 'photo' },
      { x: 576, w: 40, h: 112, o: 0.18 },
      { x: 624, w: 46, h: 150, tone: 'mist', o: 0.4 },
      { x: 684, w: 142, h: 106, tone: 'photo' },
      { x: 842, w: 46, h: 170, o: 0.16 },
      { x: 896, w: 46, h: 132, o: 0.28 },
      { x: 954, w: 46, h: 156, tone: 'mist', o: 0.45 },
      { x: 1014, w: 108, h: 162, tone: 'photo' },
      { x: 1138, w: 46, h: 118, o: 0.2 },
      { x: 1192, w: 46, h: 168, o: 0.12 },
      { x: 1252, w: 148, h: 110, tone: 'photo' },
    ],
  },
]

const PAPER = '#f6f4f0'

function PrintShape({ p, base }: { p: Print; base: number }) {
  const y = base - p.h
  const lean = p.lean ? `rotate(${p.lean} ${p.x} ${base})` : undefined
  if (p.tone !== 'photo') {
    return <rect x={p.x} y={y} width={p.w} height={p.h} rx={8} style={{ fill: p.tone === 'mist' ? 'var(--art-mist)' : PAPER }} fillOpacity={p.o ?? 1} transform={lean} />
  }
  const m = 8
  const ix = p.x + m, iy = y + m, iw = p.w - 2 * m, ih = p.h - 2 * m
  const peak1 = ix + iw * 0.38, peak2 = ix + iw * 0.8
  return (
    <g transform={lean}>
      <rect x={p.x} y={y} width={p.w} height={p.h} rx={9} fill={PAPER} />
      <rect x={ix} y={iy} width={iw} height={ih} rx={5} style={{ fill: 'var(--art-photo)' }} />
      <path d={`M${ix} ${iy + ih * 0.86} L${peak1} ${iy + ih * 0.5} L${ix + iw * 0.6} ${iy + ih * 0.7} L${peak2} ${iy + ih * 0.42} L${ix + iw} ${iy + ih * 0.62} V${iy + ih - 5} a5 5 0 0 1 -5 5 H${ix + 5} a5 5 0 0 1 -5 -5 Z`} style={{ fill: 'var(--art-mist)' }} />
      <circle cx={ix + iw * 0.74} cy={iy + ih * 0.24} r={Math.min(iw, ih) * 0.1} fill="#f2c46d" />
    </g>
  )
}

function RackArt() {
  return (
    <svg className="auth-rack" viewBox="0 0 1400 430" preserveAspectRatio="xMinYMax slice" aria-hidden="true" focusable="false">
      {SHELVES.map((s) => (
        <g key={s.y}>
          {s.prints.map((p) => <PrintShape key={p.x} p={p} base={s.y} />)}
          <rect x={-40} y={s.y} width={1480} height={14} rx={7} fill={PAPER} fillOpacity={0.9} />
        </g>
      ))}
    </svg>
  )
}

/** Background of the sign-in page: the picture an administrator chose, or the drawn shelves. */
export function LoginScene({ picture }: { picture: string | undefined }) {
  const theme = useTheme()
  return (
    <div className="auth-scene" style={artVars(theme.colors, theme.appearance === 'dark') as React.CSSProperties}>
      {picture ? <img key={picture} src={loginPictureUrl(picture)} alt="" /> : picture === '' && <RackArt />}
    </div>
  )
}

function AuthFrame({ children, title }: { children: React.ReactNode; title: string }) {
  const { t } = useI18n()
  const theme = useTheme()
  const info = useMetaInfo()
  // Nothing is drawn until it is known whether there is a picture.
  const picture = info.data ? (info.data.loginPicture ?? '') : info.isError ? '' : undefined
  return (
    <div className="auth-page">
      <LoginScene picture={picture} />
      <header className="auth-top">
        <div className="auth-brand"><img className="brand-logo" src="/logo.svg" alt="" width={40} height={40} /> {t('app.name')}</div>
        <div className="auth-tools">
          <LanguageSelect variant="name" />
          <button className="icon-btn" onClick={theme.toggle} aria-label={t('theme.toggle')} title={t(`theme.${theme.mode}`)}>
            <Icon name={theme.appearance === 'dark' ? 'moon' : 'sun'} />
          </button>
        </div>
      </header>
      {picture === '' && <p className="auth-tagline">{t('auth.tagline')}</p>}
      <main className="auth-card">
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
  // With codes by e-mail: where the code went, and a note when it did not.
  const [mail, setMail] = useState<{ sentTo: string; note: string } | null>(null)
  const [code, setCode] = useState('')
  const [error, setError] = useState('')
  const [busy, setBusy] = useState(false)
  const [checking, setChecking] = useState(false)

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

  /** Signs in; when the server asks for the captcha it is solved here and the request repeated. */
  const login = async () => {
    const user = username.trim()
    try {
      return await api.login(user, password)
    } catch (e) {
      if (!(e instanceof ApiError) || e.code !== 'captcha_required' || !e.body?.captcha) throw e
      setChecking(true)
      try {
        return await api.login(user, password, await solvePow(e.body.captcha as PowChallenge))
      } finally {
        setChecking(false)
      }
    }
  }

  const submit = async (e: React.FormEvent) => {
    e.preventDefault()
    setBusy(true)
    setError('')
    try {
      if (mfaToken) await finish(await api.loginTotp(mfaToken, code.trim()))
      else {
        const r = await login()
        if (r.mfaRequired && r.mfaToken) {
          setMfaToken(r.mfaToken)
          setCode('')
          setMail(r.mfaMethod === 'email' ? { sentTo: r.sentTo ?? '', note: mailNote(r.mailError) } : null)
        } else await finish(r)
      }
    } catch (err) {
      fail(err)
    } finally {
      setBusy(false)
    }
  }

  const mailNote = (e?: string) =>
    !e ? '' : e === 'too_many_requests' ? t('twostep.mailWait') : t('twostep.mailFailed')

  const passkeyHost = useMetaInfo().data?.features?.passkeys
  const canPasskey = passkeysUsable(passkeyHost)
  const withPasskey = async () => {
    setBusy(true)
    setError('')
    try {
      const b = await api.passkeyLoginBegin()
      const cred = await getPasskey(b.options)
      await finish(await api.passkeyLoginFinish(b.token, cred))
    } catch (e) {
      if (passkeyCancelled(e)) return
      if (e instanceof ApiError && e.status === 401) setError(t('passkey.notAccepted'))
      else fail(e)
    } finally {
      setBusy(false)
    }
  }

  const resend = async () => {
    if (!mfaToken) return
    setError('')
    try {
      const r = await api.loginEmailResend(mfaToken)
      setMail({ sentTo: r.sentTo, note: '' })
    } catch (e) {
      if (e instanceof ApiError && e.status === 429) setMail((m) => (m ? { ...m, note: t('twostep.mailWait') } : m))
      else if (e instanceof ApiError && e.status === 401) setError(t('auth.sessionExpired'))
      else setMail((m) => (m ? { ...m, note: t('twostep.mailFailed') } : m))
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
            <p className="muted">{mail ? t('twostep.loginHint', { addr: mail.sentTo }) : t('auth.codeHint')}</p>
            {mail?.note && <p className="form-error" role="status">{mail.note}</p>}
            <label className="field">
              <span>{t('auth.codeLabel')}</span>
              <input value={code} onChange={(e) => setCode(e.target.value)} autoComplete="one-time-code" inputMode="text" autoCapitalize="none" spellCheck={false} required autoFocus />
            </label>
          </>
        )}
        {checking && <p className="auth-check" role="status"><span className="spinner small" aria-hidden="true" /> {t('auth.checking')}</p>}
        {error && <p className="form-error" role="alert">{error}</p>}
        <button className="btn primary wide" disabled={busy}>{busy ? t('common.loading') : mfaToken ? t('auth.verify') : t('auth.signIn')}</button>
        {mfaToken && (
          <>
            {mail && <button type="button" className="btn ghost" onClick={() => void resend()}>{t('twostep.sendAgain')}</button>}
            <button type="button" className="btn ghost" onClick={() => { setMfaToken(null); setMail(null); setError('') }}>{t('common.back')}</button>
          </>
        )}
        {!mfaToken && canPasskey && (
          <button type="button" className="btn wide" disabled={busy} onClick={() => void withPasskey()}>
            <Icon name="key" size={16} /> {t('passkey.signIn')}
          </button>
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
        <TwoStepSetup
          onDone={async () => {
            await qc.invalidateQueries({ queryKey: ME_KEY })
            navigate('/', { replace: true })
          }}
        />
      )}
    </AuthFrame>
  )
}
