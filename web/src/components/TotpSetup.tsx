import { useState } from 'react'
import { api } from '../api/api'
import { errorMessage } from '../api/client'
import { useI18n } from '../i18n'
import { copyText, downloadText } from '../lib/clipboard'
import { useToast } from '../state/toast'
import { Icon } from './Icon'

export function RecoveryCodes({ codes }: { codes: string[] }) {
  const { t } = useI18n()
  const toast = useToast()
  return (
    <div className="stack">
      <p>{t('totp.saveCodes')}</p>
      <ul className="codes" aria-label={t('totp.recoveryCodes')}>
        {codes.map((c) => (
          <li key={c}>{c}</li>
        ))}
      </ul>
      <div className="row">
        <button className="btn" onClick={async () => ((await copyText(codes.join('\n'))) ? toast.success(t('common.copied')) : toast.error(t('common.copyFailed')))}>
          <Icon name="copy" size={16} /> {t('share.copy')}
        </button>
        <button className="btn" onClick={() => downloadText('photorack-recovery-codes.txt', `PhotoRack recovery codes\n\n${codes.join('\n')}\n`)}>
          <Icon name="download" size={16} /> {t('totp.downloadTxt')}
        </button>
      </div>
    </div>
  )
}

/** Three step TOTP enrollment: confirm password, scan QR + verify code, show recovery codes. */
export function TotpSetup({ onDone }: { onDone: () => void }) {
  const { t } = useI18n()
  const [step, setStep] = useState<'password' | 'verify' | 'codes'>('password')
  const [password, setPassword] = useState('')
  const [code, setCode] = useState('')
  const [setup, setSetup] = useState<{ secret: string; qrPng: string } | null>(null)
  const [codes, setCodes] = useState<string[]>([])
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState('')

  const start = async (e: React.FormEvent) => {
    e.preventDefault()
    setBusy(true)
    setError('')
    try {
      setSetup(await api.totpSetup(password))
      setStep('verify')
    } catch (err) {
      setError(errorMessage(err))
    } finally {
      setBusy(false)
    }
  }
  const verify = async (e: React.FormEvent) => {
    e.preventDefault()
    setBusy(true)
    setError('')
    try {
      setCodes((await api.totpEnable(code.trim())).recoveryCodes)
      setStep('codes')
    } catch (err) {
      setError(errorMessage(err))
    } finally {
      setBusy(false)
    }
  }

  if (step === 'password')
    return (
      <form className="stack" onSubmit={start}>
        <p>{t('totp.intro')}</p>
        <label className="field">
          <span>{t('totp.confirmPassword')}</span>
          <input type="password" value={password} onChange={(e) => setPassword(e.target.value)} autoComplete="current-password" required autoFocus />
        </label>
        {error && <p className="form-error" role="alert">{error}</p>}
        <div><button className="btn primary" disabled={busy || !password}>{t('common.next')}</button></div>
      </form>
    )
  if (step === 'verify' && setup)
    return (
      <form className="stack" onSubmit={verify}>
        <p>{t('totp.scan')}</p>
        <img className="qr" src={setup.qrPng} alt={t('totp.qrAlt')} width={200} height={200} />
        <p className="small-text">{t('totp.manual')} <code className="mono">{setup.secret}</code></p>
        <label className="field">
          <span>{t('totp.enterCode')}</span>
          <input value={code} onChange={(e) => setCode(e.target.value)} inputMode="numeric" autoComplete="one-time-code" pattern="[0-9]{6}" maxLength={6} required autoFocus />
        </label>
        {error && <p className="form-error" role="alert">{error}</p>}
        <div><button className="btn primary" disabled={busy || code.length !== 6}>{t('totp.enable')}</button></div>
      </form>
    )
  return (
    <div className="stack">
      <RecoveryCodes codes={codes} />
      <div>
        <button className="btn primary" onClick={onDone}>{t('totp.done')}</button>
      </div>
    </div>
  )
}
