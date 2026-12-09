/** Friendly description of a session derived from its client type and User-Agent. */
export type ClientKind = 'app' | 'browser' | 'api'

export interface ClientInfo {
  kind: ClientKind
  /** Browser name for kind "browser". */
  browser?: string
  /** Operating system / device family, when it can be told. */
  os?: string
  /** Device name reported by the mobile app. */
  device?: string
}

function detectBrowser(ua: string): string | undefined {
  if (/\bEdg(e|A|iOS)?\//.test(ua)) return 'Edge'
  if (/\bOPR\/|\bOpera\b/.test(ua)) return 'Opera'
  if (/\bSamsungBrowser\//.test(ua)) return 'Samsung Internet'
  if (/\bFirefox\/|\bFxiOS\//.test(ua)) return 'Firefox'
  if (/\b(?:Headless)?Chrome\/|\bCriOS\/|\bChromium\//.test(ua)) return 'Chrome'
  if (/\bSafari\//.test(ua) || /\bVersion\/[\d.]+.*Safari/.test(ua)) return 'Safari'
  return undefined
}

function detectOs(ua: string): string | undefined {
  if (/iPhone/.test(ua)) return 'iPhone'
  if (/iPad/.test(ua)) return 'iPad'
  if (/Android/.test(ua)) return 'Android'
  if (/Windows/.test(ua)) return 'Windows'
  if (/CrOS/.test(ua)) return 'ChromeOS'
  if (/Mac OS X|Macintosh/.test(ua)) return 'macOS'
  if (/Linux|X11/.test(ua)) return 'Linux'
  return undefined
}

/**
 * Classifies a session. The mobile client (or a PhotoRack user agent, including the pre-rename "PhotoFolder" one) is "app"; a user agent that
 * looks like a browser is "browser"; everything else (curl, scripts, empty) is a generic "api" client.
 */
export function parseClient(client: string | undefined, userAgent: string | undefined, deviceName?: string): ClientInfo {
  const ua = userAgent ?? ''
  if (client === 'mobile' || /PhotoRack|PhotoFolder/i.test(ua)) return { kind: 'app', device: deviceName || undefined, os: detectOs(ua) }
  if (/^Mozilla\//.test(ua)) {
    const browser = detectBrowser(ua)
    if (browser) return { kind: 'browser', browser, os: detectOs(ua) }
  }
  return { kind: 'api' }
}

/** Short English-neutral key parts; the caller supplies translated templates. */
export function describeClient(
  c: ClientInfo,
  tr: { app: (device: string) => string; appNoDevice: string; api: string; browserOn: (browser: string, os: string) => string; browser: (browser: string) => string },
): string {
  if (c.kind === 'app') return c.device ? tr.app(c.device) : tr.appNoDevice
  if (c.kind === 'api') return tr.api
  return c.os ? tr.browserOn(c.browser ?? '', c.os) : tr.browser(c.browser ?? '')
}

/** Relative time ("5 minutes ago") with Intl; falls back to the absolute date for old values. */
export function relativeTime(iso: string, now: number, locale: string): string {
  const diff = new Date(iso).getTime() - now
  const abs = Math.abs(diff)
  const rtf = new Intl.RelativeTimeFormat(locale, { numeric: 'auto' })
  if (abs < 45_000) return rtf.format(0, 'second')
  const units: [Intl.RelativeTimeFormatUnit, number][] = [
    ['minute', 60_000],
    ['hour', 3_600_000],
    ['day', 86_400_000],
    ['month', 30 * 86_400_000],
    ['year', 365 * 86_400_000],
  ]
  let chosen = units[0]
  for (const u of units) if (abs >= u[1]) chosen = u
  return rtf.format(Math.round(diff / chosen[1]), chosen[0])
}
