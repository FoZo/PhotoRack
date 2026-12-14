import type { TKey } from '../i18n'

/** Translation of a delivery error reported by the server (server/internal/notify/send.go). */
export function channelErrorKey(msg: string): { key: TKey; params?: Record<string, string> } | null {
  const n = /(\d{3})$/.exec(msg)?.[1] ?? ''
  if (/^the service answered HTTP/.test(msg)) return { key: 'sec.e.http', params: { n } }
  if (/^mail server refused \(sign-in\)/.test(msg)) return { key: 'sec.e.auth', params: { n } }
  if (/^mail server refused/.test(msg)) return { key: 'sec.e.smtp', params: { n } }
  if (/does not offer STARTTLS/.test(msg)) return { key: 'sec.e.starttls' }
  if (/certificate/.test(msg)) return { key: 'sec.e.cert' }
  if (/host name not found/.test(msg)) return { key: 'sec.e.dns' }
  if (/no answer in time/.test(msg)) return { key: 'sec.e.timeout' }
  if (/connection refused/.test(msg)) return { key: 'sec.e.refused' }
  if (/address is not allowed/.test(msg)) return { key: 'sec.e.addr' }
  return null
}
