import { useRef, useState } from 'react'
import { api } from '../api/api'
import { ApiError, errorMessage } from '../api/client'
import type { Vault } from '../api/types'
import { useI18n } from '../i18n'
import { describeClient, parseClient } from '../lib/ua'
import { addDot, dotAt, forgetPin, loadPin, patternSecret, savePin, validPattern, validPin, type PinKind } from '../lib/vaultPin'

/** Digits typed with the keyboard or the on-screen keys; sent with Enter or OK. */
export function PinPad({ onSubmit, disabled, action }: { onSubmit: (pin: string) => void; disabled?: boolean; action: string }) {
  const { t } = useI18n()
  const [pin, setPin] = useState('')
  const add = (d: string) => !disabled && setPin((p) => (p.length < 16 ? p + d : p))
  const ok = () => {
    if (disabled || !validPin(pin)) return
    const p = pin
    setPin('')
    onSubmit(p)
  }
  return (
    <div className="pin-pad">
      <input
        className="pin-input"
        type="password"
        inputMode="numeric"
        autoComplete="off"
        aria-label={t('vaultpin.pinUnlockHint')}
        value={pin}
        disabled={disabled}
        autoFocus
        onChange={(e) => setPin(e.target.value.replace(/\D/g, '').slice(0, 16))}
        onKeyDown={(e) => {
          if (e.key === 'Enter') {
            e.preventDefault()
            ok()
          }
        }}
      />
      <div className="pin-keys">
        {['1', '2', '3', '4', '5', '6', '7', '8', '9'].map((d) => (
          <button key={d} type="button" className="btn" disabled={disabled} onClick={() => add(d)}>{d}</button>
        ))}
        <button type="button" className="btn" disabled={disabled} aria-label="⌫" onClick={() => setPin((p) => p.slice(0, -1))}>⌫</button>
        <button type="button" className="btn" disabled={disabled} onClick={() => add('0')}>0</button>
        <button type="button" className="btn primary" disabled={disabled || !validPin(pin)} onClick={ok}>{action}</button>
      </div>
    </div>
  )
}

const SIZE = 240

/** 3x3 dots joined with the mouse or a finger; reports the dots when released. */
export function PatternPad({ onComplete, disabled, error }: { onComplete: (dots: number[]) => void; disabled?: boolean; error?: boolean }) {
  const { t } = useI18n()
  const [dots, setDots] = useState<number[]>([])
  const [finger, setFinger] = useState<{ x: number; y: number } | null>(null)
  const drawing = useRef(false)
  const ref = useRef<SVGSVGElement>(null)
  const pos = (e: React.PointerEvent) => {
    const r = ref.current!.getBoundingClientRect()
    return { x: ((e.clientX - r.left) * SIZE) / r.width, y: ((e.clientY - r.top) * SIZE) / r.height }
  }
  const hit = (p: { x: number; y: number }) => {
    const i = dotAt(p.x, p.y, SIZE)
    if (i !== null) setDots((d) => addDot(d, i))
  }
  const center = (i: number) => ({ x: (SIZE / 3) * (i % 3) + SIZE / 6, y: (SIZE / 3) * Math.floor(i / 3) + SIZE / 6 })
  const end = () => {
    if (!drawing.current) return
    drawing.current = false
    setFinger(null)
    setDots((d) => {
      if (d.length) onComplete(d)
      return []
    })
  }
  const last = dots.length ? center(dots[dots.length - 1]) : null
  return (
    <svg
      ref={ref}
      className={`pattern-pad${error ? ' error' : ''}`}
      viewBox={`0 0 ${SIZE} ${SIZE}`}
      role="img"
      aria-label={t('vaultpin.draw')}
      onPointerDown={(e) => {
        if (disabled) return
        ref.current?.setPointerCapture(e.pointerId)
        drawing.current = true
        setDots([])
        const p = pos(e)
        setFinger(p)
        hit(p)
      }}
      onPointerMove={(e) => {
        if (!drawing.current) return
        const p = pos(e)
        setFinger(p)
        hit(p)
      }}
      onPointerUp={end}
      onPointerCancel={end}
    >
      {dots.slice(1).map((d, i) => {
        const a = center(dots[i]), b = center(d)
        return <line key={i} x1={a.x} y1={a.y} x2={b.x} y2={b.y} />
      })}
      {last && finger && <line x1={last.x} y1={last.y} x2={finger.x} y2={finger.y} />}
      {Array.from({ length: 9 }, (_, i) => {
        const c = center(i)
        return <circle key={i} cx={c.x} cy={c.y} r={dots.includes(i) ? 11 : 7} className={dots.includes(i) ? 'on' : undefined} />
      })}
    </svg>
  )
}

/** Unlocking with the PIN or pattern stored in this browser. */
export function PinUnlock({ vault, userId, onUnlocked, onGone }: { vault: Vault; userId: number; onUnlocked: (v: Vault) => void; onGone: (why: string) => void }) {
  const { t } = useI18n()
  const creds = loadPin(userId, vault.id)
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const [round, setRound] = useState(0)
  if (!creds) return null
  const tryIt = async (secret: string) => {
    setBusy(true)
    setError(null)
    try {
      onUnlocked(await api.vaultUnlockDevice(vault.id, creds.deviceId, creds.deviceKey, secret))
    } catch (e) {
      if (e instanceof ApiError && e.code === 'vault_pin_removed') {
        forgetPin(userId, vault.id)
        onGone(t('vaultpin.removed'))
      } else if (e instanceof ApiError && e.code === 'vault_bad_secret') {
        const left = e.body?.attemptsLeft
        if (typeof left === 'number') setError(t('vaultpin.wrong', { n: left }))
        else {
          forgetPin(userId, vault.id)
          onGone(t('vaultpin.removed'))
        }
      } else setError(errorMessage(e))
      setRound((r) => r + 1)
    } finally {
      setBusy(false)
    }
  }
  return (
    <div className="stack pin-unlock">
      <p className="muted">{creds.kind === 'pattern' ? t('vaultpin.patternUnlockHint') : t('vaultpin.pinUnlockHint')}</p>
      {creds.kind === 'pattern' ? (
        <PatternPad
          key={round}
          disabled={busy}
          error={!!error}
          onComplete={(d) => (validPattern(d) ? void tryIt(patternSecret(d)) : setError(t('vaultpin.patternShort')))}
        />
      ) : (
        <PinPad key={round} disabled={busy} action={t('vault.unlock')} onSubmit={(p) => void tryIt(p)} />
      )}
      <p className="form-error" role="alert">{error}</p>
    </div>
  )
}

/** Turning the PIN or pattern of this browser on and off (vault settings). */
export function PinSettings({ vault, userId, onChanged }: { vault: Vault; userId: number; onChanged: () => void }) {
  const { t } = useI18n()
  const [creds, setCreds] = useState(() => loadPin(userId, vault.id))
  const [kind, setKind] = useState<PinKind>('pin')
  const [first, setFirst] = useState<string | null>(null)
  const [secret, setSecret] = useState<string | null>(null)
  const [password, setPassword] = useState('')
  const [error, setError] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)
  const [round, setRound] = useState(0)
  const [setting, setSetting] = useState(false)

  const reset = () => {
    setFirst(null)
    setSecret(null)
    setPassword('')
    setRound((r) => r + 1)
  }
  const entered = (s: string) => {
    if (first === null) {
      setFirst(s)
      setError(null)
    } else if (first !== s) {
      setFirst(null)
      setError(t('vaultpin.mismatch'))
    } else {
      setSecret(s)
      setError(null)
    }
    setRound((r) => r + 1)
  }
  const enable = async () => {
    if (!secret || !password) return
    setBusy(true)
    setError(null)
    try {
      const old = creds
      const name = describeClient(parseClient('web', navigator.userAgent), {
        app: (device: string) => t('sess.app', { device }),
        appNoDevice: t('sess.appNoDevice'),
        api: t('sess.api'),
        browserOn: (browser: string, os: string) => t('sess.browserOn', { browser, os }),
        browser: (browser: string) => browser,
      })
      const r = await api.vaultAddDevice(vault.id, name, password, secret)
      const c = { deviceId: r.deviceId, deviceKey: r.deviceKey, kind }
      savePin(userId, vault.id, c)
      if (old) await api.vaultRevokeDevice(vault.id, old.deviceId).catch(() => {})
      setCreds(c)
      setSetting(false)
      reset()
      onChanged()
    } catch (e) {
      setError(e instanceof ApiError && e.code === 'vault_bad_secret' ? t('err.vault_bad_secret') : errorMessage(e))
    } finally {
      setBusy(false)
    }
  }
  const disable = async () => {
    if (!creds) return
    setBusy(true)
    try {
      await api.vaultRevokeDevice(vault.id, creds.deviceId).catch((e) => {
        if (!(e instanceof ApiError && e.status === 404)) throw e
      })
      forgetPin(userId, vault.id)
      setCreds(null)
      onChanged()
    } catch (e) {
      setError(errorMessage(e))
    } finally {
      setBusy(false)
    }
  }

  if (!setting) {
    return (
      <div className="stack">
        <p className="muted small-text">{creds ? (creds.kind === 'pattern' ? t('vaultpin.onPattern') : t('vaultpin.onPin')) : t('vaultpin.offHint')}</p>
        <p className="muted small-text">{t('vaultpin.browserHint')}</p>
        <div className="row wrap">
          <button className="btn primary small" disabled={busy || vault.locked} onClick={() => setSetting(true)}>
            {creds ? t('vaultpin.change') : t('vaultpin.turnOn')}
          </button>
          {creds && <button className="btn small danger" disabled={busy} onClick={() => void disable()}>{t('vaultpin.turnOff')}</button>}
        </div>
        {error && <p className="form-error" role="alert">{error}</p>}
      </div>
    )
  }
  const prompt = kind === 'pin' ? (first === null ? t('vaultpin.enter') : t('vaultpin.repeat')) : first === null ? t('vaultpin.draw') : t('vaultpin.drawRepeat')
  return (
    <div className="stack">
      <div className="row wrap" role="radiogroup">
        {(['pin', 'pattern'] as const).map((k) => (
          <button
            key={k}
            type="button"
            role="radio"
            aria-checked={kind === k}
            className={`btn small${kind === k ? ' primary' : ''}`}
            onClick={() => {
              setKind(k)
              setError(null)
              reset()
            }}
          >
            {k === 'pin' ? t('vaultpin.kindPin') : t('vaultpin.kindPattern')}
          </button>
        ))}
      </div>
      <p className="muted small-text">{t('vaultpin.setupHint')}</p>
      {secret === null ? (
        <>
          <strong>{prompt}</strong>
          {kind === 'pin' ? (
            <PinPad key={round} action={t('common.next')} onSubmit={entered} />
          ) : (
            <PatternPad key={round} onComplete={(d) => (validPattern(d) ? entered(patternSecret(d)) : setError(t('vaultpin.patternShort')))} />
          )}
        </>
      ) : (
        <form
          className="stack"
          onSubmit={(e) => {
            e.preventDefault()
            void enable()
          }}
        >
          <label className="field">
            <span>{t('vault.password')}</span>
            <input type="password" autoComplete="current-password" value={password} onChange={(e) => setPassword(e.target.value)} autoFocus />
          </label>
          <div className="row">
            <button type="submit" className="btn primary small" disabled={busy || !password}>{t('vaultpin.turnOn')}</button>
          </div>
        </form>
      )}
      {error && <p className="form-error" role="alert">{error}</p>}
      <div className="row">
        <button
          type="button"
          className="btn small"
          onClick={() => {
            setSetting(false)
            setError(null)
            reset()
          }}
        >
          {t('common.cancel')}
        </button>
      </div>
    </div>
  )
}
