import { tGlobal, type TKey } from '../i18n'

export class ApiError extends Error {
  status: number
  code: string
  retryAfter?: number
  /** Whole decoded JSON body (some errors carry extra fields such as vaultId). */
  body?: Record<string, unknown>
  constructor(status: number, code: string, message: string, retryAfter?: number, body?: Record<string, unknown>) {
    super(message)
    this.body = body
    this.status = status
    this.code = code
    this.retryAfter = retryAfter
  }
}

interface Handlers {
  onUnauthorized: () => void
  onEnrollment: () => void
}

let handlers: Handlers = { onUnauthorized: () => {}, onEnrollment: () => {} }

export function setAuthHandlers(h: Handlers) {
  handlers = h
}

export const API = '/api/v1'

/**
 * Hooks for the vault feature: successful requests below /vaults/{id} count as activity (the server's
 * idle timer is reset by them) and a 423 vault_locked from anywhere reports that the vault locked.
 */
export interface VaultHooks {
  onActivity: (vaultId: number) => void
  onLocked: (vaultId: number | null) => void
}
let vaultHooks: VaultHooks = { onActivity: () => {}, onLocked: () => {} }
export function setVaultHooks(h: VaultHooks) {
  vaultHooks = h
}

/** Vault id of an API path like `/vaults/3/browse`, or null. */
export function vaultIdOfPath(path: string): number | null {
  const m = /^\/vaults\/(\d+)(?:\/|$|\?)/.exec(path)
  return m ? Number(m[1]) : null
}

export interface RequestOptions {
  method?: string
  query?: Record<string, string | number | boolean | undefined | null>
  body?: unknown
  /** Sent as it is instead of a JSON body. */
  raw?: Blob
  signal?: AbortSignal
  /** Do not trigger the global 401/403 redirects (login form, public pages). */
  quiet?: boolean
  headers?: Record<string, string>
}

export function qs(query?: RequestOptions['query']): string {
  if (!query) return ''
  const p = new URLSearchParams()
  for (const [k, v] of Object.entries(query)) {
    if (v === undefined || v === null || v === '') continue
    p.set(k, String(v))
  }
  const s = p.toString()
  return s ? `?${s}` : ''
}

export async function parseError(res: Response): Promise<ApiError> {
  let code = 'internal'
  let message = res.statusText
  let body: Record<string, unknown> | undefined
  try {
    const data = await res.json()
    body = data
    if (data?.error) {
      code = data.error.code ?? code
      message = data.error.message ?? message
    }
  } catch {
    /* body is not JSON */
  }
  const ra = res.headers.get('Retry-After')
  return new ApiError(res.status, code, message, ra ? Number(ra) : undefined, body)
}

export function handleStatus(err: ApiError, quiet?: boolean) {
  if (quiet) return
  if (err.status === 401) handlers.onUnauthorized()
  else if (err.status === 403 && err.code === 'mfa_enrollment_required') handlers.onEnrollment()
}

export async function request<T>(path: string, opts: RequestOptions = {}): Promise<T> {
  const headers: Record<string, string> = { 'X-PhotoRack-Request': '1', ...opts.headers }
  let body: BodyInit | undefined
  if (opts.body !== undefined) {
    headers['Content-Type'] = 'application/json'
    body = JSON.stringify(opts.body)
  } else if (opts.raw) {
    headers['Content-Type'] = 'text/plain'
    body = opts.raw
  }
  const res = await fetch(`${API}${path}${qs(opts.query)}`, {
    method: opts.method ?? 'GET',
    credentials: 'include',
    headers,
    body,
    signal: opts.signal,
  })
  if (!res.ok) {
    const err = await parseError(res)
    handleStatus(err, opts.quiet)
    if (err.status === 423 && err.code === 'vault_locked') vaultHooks.onLocked(vaultIdOfPath(path))
    throw err
  }
  const vid = vaultIdOfPath(path)
  if (vid !== null) vaultHooks.onActivity(vid)
  if (res.status === 204) return undefined as T
  const text = await res.text()
  return (text ? JSON.parse(text) : undefined) as T
}

/**
 * User-facing, translated message for any error. Server messages are English-only, so only the
 * error code is used to pick a bg/en text; anything unknown falls back to a generic message.
 */
export function errorMessage(e: unknown): string {
  if (e instanceof ApiError) {
    const key = `err.${e.code}` as TKey
    const s = tGlobal(key, { s: e.retryAfter ?? 60 })
    if (s !== key) return s
    if (e.status === 401) return tGlobal('err.unauthorized')
    if (e.status === 403) return tGlobal('err.forbidden')
    if (e.status === 404) return tGlobal('err.not_found')
    if (e.status === 409) return tGlobal('err.conflict')
    if (e.status === 429) return tGlobal('err.too_many_requests', { s: e.retryAfter ?? 60 })
    if (e.status >= 500) return tGlobal('err.internal')
    return tGlobal('err.generic')
  }
  if (e instanceof DOMException && e.name === 'AbortError') return tGlobal('err.generic')
  if (e instanceof TypeError) return tGlobal('err.network')
  return tGlobal('err.generic')
}

/** Translated text for a per-item failure reported inside a 200 response (move/copy results). */
export function itemErrorMessage(): string {
  return tGlobal('err.itemFailed')
}

/** Translated text for one failed item of a move/copy batch, chosen by its error code. */
export function itemErrorText(code: string | undefined): string {
  const key = `err.${code ?? ''}` as TKey
  const s = code ? tGlobal(key) : key
  return s !== key ? s : tGlobal('err.itemFailed')
}
