import { useQuery } from '@tanstack/react-query'
import { useMemo } from 'react'
import { useNavigate } from 'react-router-dom'
import { api } from '../api/api'
import { ErrorState, Spinner } from '../components/common'
import { Icon } from '../components/Icon'
import { useI18n } from '../i18n'
import { copyText } from '../lib/clipboard'
import { formatBytes } from '../lib/format'
import { qrPath } from '../lib/qr'
import { useTheme } from '../state/theme'
import { useToast } from '../state/toast'

function Qr({ text, label }: { text: string; label: string }) {
  const q = useMemo(() => qrPath(text), [text])
  const pad = 4
  const s = q.size + pad * 2
  return (
    <svg className="qr" viewBox={`${-pad} ${-pad} ${s} ${s}`} role="img" aria-label={label} shapeRendering="crispEdges">
      <rect x={-pad} y={-pad} width={s} height={s} fill="#fff" />
      <path d={q.path} fill="#000" />
    </svg>
  )
}

/** Public page (also reachable from the login screen): download the Android app and sign in on the phone. */
export function AppPage() {
  const { t, lang, setLang } = useI18n()
  const toast = useToast()
  const theme = useTheme()
  const navigate = useNavigate()
  const info = useQuery({ queryKey: ['app-info'], queryFn: api.appInfo, retry: 1 })
  const origin = window.location.origin
  const android = info.data?.android
  const apkUrl = android?.available && android.url ? new URL(android.url, origin).href : null
  const ios = info.data?.ios.url

  const copy = async (text: string) => ((await copyText(text)) ? toast.success(t('common.copied')) : toast.error(t('common.copyFailed')))

  return (
    <div className="public-page">
      <header className="public-bar">
        <button className="btn small ghost" onClick={() => (window.history.length > 1 ? navigate(-1) : navigate('/'))}>
          <Icon name="left" size={16} /> {t('app.back')}
        </button>
        <span className="brand"><img className="brand-logo" src="/logo.svg" alt="" width={24} height={24} /> {t('app.name')}</span>
        <span className="grow" />
        <button className="btn small ghost" onClick={() => setLang(lang === 'bg' ? 'en' : 'bg')}>{lang === 'bg' ? 'EN' : 'BG'}</button>
        <button className="icon-btn" onClick={theme.toggle} aria-label={t('theme.toggle')}><Icon name={theme.appearance === 'dark' ? 'moon' : 'sun'} /></button>
      </header>
      <div className="public-body app-page">
        <h1>{t('app.page.title')}</h1>
        <p className="muted">{t('app.page.intro')}</p>
        {info.isLoading ? (
          <Spinner />
        ) : info.isError ? (
          <ErrorState error={info.error} onRetry={() => void info.refetch()} />
        ) : (
          <>
            <section className="card app-card">
              <div className="stack grow">
                <h2>{t('app.android')}</h2>
                {apkUrl && android ? (
                  <>
                    <div>
                      <a className="btn primary" href={apkUrl} download>
                        <Icon name="download" size={18} /> {t('app.download')}
                      </a>
                    </div>
                    <dl className="kv">
                      {android.version && (<><dt>{t('app.version')}</dt><dd>{android.version}</dd></>)}
                      {android.size ? (<><dt>{t('app.size')}</dt><dd>{formatBytes(android.size)}</dd></>) : null}
                      {android.sha256 && (<><dt>{t('app.sha256')}</dt><dd className="mono wrap-anywhere">{android.sha256}</dd></>)}
                      <dt>{t('app.url')}</dt><dd className="mono wrap-anywhere">{apkUrl}</dd>
                    </dl>
                  </>
                ) : (
                  <p className="muted">{t('app.unavailable')}</p>
                )}
              </div>
              {apkUrl && (
                <figure className="qr-fig">
                  <Qr text={apkUrl} label={t('app.qrAlt')} />
                  <figcaption className="muted small-text">{t('app.scan')}</figcaption>
                </figure>
              )}
            </section>
            {apkUrl && (
              <section className="card stack">
                <h2>{t('app.install')}</h2>
                <ol className="steps">
                  <li>{t('app.step1')}</li>
                  <li>{t('app.step2')}</li>
                  <li>{t('app.step3')}</li>
                  <li>{t('app.step4')}</li>
                </ol>
              </section>
            )}
            {ios && (
              <section className="card stack">
                <h2>{t('app.ios')}</h2>
                <div><a className="btn" href={ios} target="_blank" rel="noopener noreferrer"><Icon name="external" size={16} /> {t('app.iosOpen')}</a></div>
              </section>
            )}
            <section className="card stack">
              <h2>{t('app.login')}</h2>
              <p>{t('app.loginText')}</p>
              <div className="row">
                <input className="grow mono" readOnly value={origin} aria-label={t('app.serverUrl')} onFocus={(e) => e.target.select()} />
                <button className="btn" onClick={() => void copy(origin)}><Icon name="copy" size={16} /> {t('app.copy')}</button>
              </div>
            </section>
          </>
        )}
      </div>
    </div>
  )
}
