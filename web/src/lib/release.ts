/**
 * New-version detection. The server has no internet access by design, so the ADMIN's browser asks
 * GitHub for the newest release (no credentials, no referrer) and caches the answer.
 */

/** Single place that names the project repository. */
export const REPO = 'FoZo/PhotoRack'
export const REPO_URL = `https://github.com/${REPO}`
export const RELEASES_API_URL = `https://api.github.com/repos/${REPO}/releases/latest`
export const RELEASES_PAGE_URL = `${REPO_URL}/releases`
export const UPGRADING_URL = `${REPO_URL}/blob/main/docs/UPGRADING.md`

export const CACHE_KEY = 'photorack_release_check'
export const CACHE_TTL_MS = 12 * 60 * 60 * 1000
/** Failed lookups (rate limit, offline) are retried after this long, not every page view. */
export const FAILURE_TTL_MS = 15 * 60 * 1000
const MAX_NOTES = 20000

// ---- semver ----

export interface Semver {
  major: number
  minor: number
  patch: number
  pre: string[]
}

/** Parses "1.2.3", "v1.2.3", "1.2.3-rc.1" (build metadata is ignored). Returns null for anything else, e.g. "dev". */
export function parseSemver(s: string): Semver | null {
  const m = /^v?(\d+)\.(\d+)\.(\d+)(?:-([0-9A-Za-z.-]+))?(?:\+[0-9A-Za-z.-]+)?$/.exec(s.trim())
  if (!m) return null
  return { major: Number(m[1]), minor: Number(m[2]), patch: Number(m[3]), pre: m[4] ? m[4].split('.') : [] }
}

function cmpPre(a: string[], b: string[]): number {
  // A version without pre-release identifiers is greater than one with.
  if (!a.length || !b.length) return a.length === b.length ? 0 : a.length ? -1 : 1
  for (let i = 0; i < Math.max(a.length, b.length); i++) {
    if (a[i] === undefined) return -1
    if (b[i] === undefined) return 1
    const an = /^\d+$/.test(a[i]), bn = /^\d+$/.test(b[i])
    if (an && bn) {
      const d = Number(a[i]) - Number(b[i])
      if (d) return d < 0 ? -1 : 1
    } else if (an !== bn) return an ? -1 : 1
    else if (a[i] !== b[i]) return a[i] < b[i] ? -1 : 1
  }
  return 0
}

/** Negative / 0 / positive like a sort comparator; null when either side is not a version. */
export function compareSemver(a: string, b: string): number | null {
  const x = parseSemver(a), y = parseSemver(b)
  if (!x || !y) return null
  for (const k of ['major', 'minor', 'patch'] as const) {
    if (x[k] !== y[k]) return x[k] < y[k] ? -1 : 1
  }
  return cmpPre(x.pre, y.pre)
}

/** True when `latest` is a newer version than `current`. An unparsable current ("dev") never counts as outdated. */
export function isNewer(latest: string, current: string): boolean {
  const c = compareSemver(latest, current)
  return c !== null && c > 0
}

// ---- release lookup ----

export interface ReleaseInfo {
  version: string
  tag: string
  name: string
  notes: string
  url: string
  publishedAt: string | null
}

export type CheckStatus = 'ok' | 'rate_limited' | 'offline' | 'error'

export interface CheckResult {
  status: CheckStatus
  checkedAt: number
  /** Latest known release (possibly from an older successful check when the current one failed). */
  release: ReleaseInfo | null
}

export interface KV {
  getItem(k: string): string | null
  setItem(k: string, v: string): void
}

export interface CheckDeps {
  fetchFn?: typeof fetch
  storage?: KV | null
  now?: () => number
  force?: boolean
}

let memory: CheckResult | null = null
let inflight: Promise<CheckResult> | null = null

/** Test helper. */
export function resetReleaseCache() {
  memory = null
  inflight = null
}

function defaultStorage(): KV | null {
  try {
    return typeof localStorage === 'undefined' ? null : localStorage
  } catch {
    return null
  }
}

function fresh(r: CheckResult, now: number): boolean {
  return now - r.checkedAt < (r.status === 'ok' ? CACHE_TTL_MS : FAILURE_TTL_MS)
}

function loadCached(st: KV | null): CheckResult | null {
  if (!st) return null
  try {
    const raw = st.getItem(CACHE_KEY)
    if (!raw) return null
    const v = JSON.parse(raw) as CheckResult
    if (typeof v?.checkedAt !== 'number' || !['ok', 'rate_limited', 'offline', 'error'].includes(v.status)) return null
    if (v.release && !(typeof v.release.version === 'string' && parseSemver(v.release.version))) return null
    return v
  } catch {
    return null
  }
}

/** Accept only links into the project repository; anything else falls back to the releases page. */
export function safeReleaseUrl(u: unknown): string {
  if (typeof u === 'string' && u.startsWith(`${REPO_URL}/`)) {
    try {
      const url = new URL(u)
      if (url.protocol === 'https:' && url.hostname === 'github.com') return url.toString()
    } catch { /* fall through */ }
  }
  return RELEASES_PAGE_URL
}

function toRelease(j: unknown): ReleaseInfo | null {
  if (!j || typeof j !== 'object') return null
  const o = j as Record<string, unknown>
  if (typeof o.tag_name !== 'string' || o.draft === true || o.prerelease === true) return null
  const p = parseSemver(o.tag_name)
  if (!p) return null
  const version = `${p.major}.${p.minor}.${p.patch}${p.pre.length ? '-' + p.pre.join('.') : ''}`
  return {
    version,
    tag: o.tag_name.slice(0, 64),
    name: typeof o.name === 'string' ? o.name.slice(0, 200) : '',
    notes: typeof o.body === 'string' ? o.body.slice(0, MAX_NOTES) : '',
    url: safeReleaseUrl(o.html_url),
    publishedAt: typeof o.published_at === 'string' ? o.published_at.slice(0, 40) : null,
  }
}

async function fetchRelease(f: typeof fetch): Promise<{ status: CheckStatus; release: ReleaseInfo | null }> {
  const ctl = typeof AbortController !== 'undefined' ? new AbortController() : null
  const timer = ctl ? setTimeout(() => ctl.abort(), 10000) : null
  try {
    const res = await f(RELEASES_API_URL, {
      method: 'GET',
      credentials: 'omit',
      referrerPolicy: 'no-referrer',
      cache: 'no-store',
      headers: { Accept: 'application/vnd.github+json' },
      signal: ctl?.signal,
    })
    if (res.status === 403 || res.status === 429) return { status: 'rate_limited', release: null }
    if (res.status === 404) return { status: 'ok', release: null } // no release published yet
    if (!res.ok) return { status: 'error', release: null }
    const rel = toRelease(await res.json())
    return rel ? { status: 'ok', release: rel } : { status: 'error', release: null }
  } catch (e) {
    return { status: e instanceof TypeError || (e instanceof DOMException && e.name === 'AbortError') ? 'offline' : 'error', release: null }
  } finally {
    if (timer) clearTimeout(timer)
  }
}

/**
 * Latest release, cached in memory and localStorage for 12 hours (failures for 15 minutes). A
 * failed lookup keeps showing the last successful result.
 */
export function checkLatestRelease(deps: CheckDeps = {}): Promise<CheckResult> {
  const now = (deps.now ?? Date.now)()
  const st = deps.storage === undefined ? defaultStorage() : deps.storage
  if (!deps.force) {
    if (memory && fresh(memory, now)) return Promise.resolve(memory)
    const c = loadCached(st)
    if (c && fresh(c, now)) {
      memory = c
      return Promise.resolve(c)
    }
  }
  if (inflight) return inflight
  const prev = memory ?? loadCached(st)
  const f = deps.fetchFn ?? ((...a: Parameters<typeof fetch>) => fetch(...a))
  inflight = fetchRelease(f)
    .then((r) => {
      const res: CheckResult = { status: r.status, checkedAt: now, release: r.status === 'ok' ? r.release : (prev?.release ?? null) }
      memory = res
      try {
        st?.setItem(CACHE_KEY, JSON.stringify(res))
      } catch { /* storage full or blocked: memory cache still works */ }
      return res
    })
    .finally(() => {
      inflight = null
    })
  return inflight
}

// ---- release notes (plain text, no HTML) ----

export interface NoteBlock {
  kind: 'h' | 'li' | 'p'
  text: string
}

/** Reduces GitHub-flavoured markdown to headings, list items and paragraphs of plain text. */
export function notesToBlocks(md: string, maxBlocks = 60): NoteBlock[] {
  const out: NoteBlock[] = []
  let para: string[] = []
  const flush = () => {
    if (para.length) out.push({ kind: 'p', text: para.join(' ') })
    para = []
  }
  const plain = (s: string) =>
    s
      .replace(/!\[([^\]]*)\]\([^)]*\)/g, '$1')
      .replace(/\[([^\]]+)\]\([^)]*\)/g, '$1')
      .replace(/<[^>]*>/g, '')
      .replace(/(\*\*|__|`|~~)/g, '')
      .replace(/(^|\s)[*_]([^*_]+)[*_](?=\s|$)/g, '$1$2')
      .trim()
  let inFence = false
  for (const raw of md.replace(/\r/g, '').split('\n')) {
    if (/^\s*(```|~~~)/.test(raw)) {
      inFence = !inFence
      flush()
      continue
    }
    const line = inFence ? raw.trimEnd() : raw.trim()
    if (!line) {
      flush()
      continue
    }
    const h = !inFence && /^#{1,6}\s+(.*)$/.exec(line)
    const li = !inFence && /^[-*+]\s+(.*)$/.exec(line)
    if (h) {
      flush()
      out.push({ kind: 'h', text: plain(h[1]) })
    } else if (li) {
      flush()
      out.push({ kind: 'li', text: plain(li[1]) })
    } else if (inFence) {
      flush()
      out.push({ kind: 'p', text: line })
    } else para.push(plain(line))
    if (out.length >= maxBlocks) break
  }
  flush()
  return out.filter((b) => b.text).slice(0, maxBlocks)
}

/** Commands shown to the admin (shell text, never translated). */
export function updateCommands(version: string): string[] {
  return [
    'docker compose -f deploy/docker-compose.yml --env-file deploy/.env pull',
    'docker compose -f deploy/docker-compose.yml --env-file deploy/.env up -d',
    `# pin or roll back: PHOTORACK_VERSION=${version} in deploy/.env`,
  ]
}
