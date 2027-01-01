import type { QueryClient } from '@tanstack/react-query'
import { API, ApiError, errorMessage, handleStatus, parseError, request } from '../api/client'
import type { ConflictPolicy, UploadInit } from '../api/types'
import { contentRange, type Candidate } from '../lib/chunks'

export type UploadStatus = 'queued' | 'uploading' | 'done' | 'error' | 'skipped' | 'canceled'

export interface UploadItem {
  id: number
  file: File
  relativePath: string
  directory: string
  conflict: ConflictPolicy
  status: UploadStatus
  sent: number
  size: number
  error?: string
  uploadId?: string
  chunkSize?: number
  note?: 'exists' | 'skipped'
}

const PARALLEL = 3
const MAX_RETRIES = 4

class UploadManager {
  items: UploadItem[] = []
  skippedNames: string[] = []
  panelOpen = false
  version = 0
  private listeners = new Set<() => void>()
  private seq = 0
  private active = new Map<number, AbortController>()
  private qc: QueryClient | null = null
  private invalidateTimer: ReturnType<typeof setTimeout> | null = null
  private notifyTimer: ReturnType<typeof setTimeout> | null = null

  setQueryClient(qc: QueryClient) {
    this.qc = qc
  }

  subscribe = (cb: () => void) => {
    this.listeners.add(cb)
    return () => this.listeners.delete(cb)
  }
  getVersion = () => this.version

  private notify(immediate = true) {
    if (!immediate) {
      if (this.notifyTimer) return
      this.notifyTimer = setTimeout(() => {
        this.notifyTimer = null
        this.notify()
      }, 120)
      return
    }
    this.version++
    for (const l of this.listeners) l()
  }

  setPanelOpen(v: boolean) {
    this.panelOpen = v
    this.notify()
  }

  enqueue(cands: Candidate[], directory: string, conflict: ConflictPolicy, skipped: string[] = []) {
    for (const c of cands) {
      this.items.push({
        id: ++this.seq,
        file: c.file,
        relativePath: c.relativePath,
        directory,
        conflict,
        status: 'queued',
        sent: 0,
        size: c.file.size,
      })
    }
    this.skippedNames = [...this.skippedNames, ...skipped]
    this.panelOpen = true
    this.notify()
    this.pump()
  }

  private pump() {
    const running = this.items.filter((i) => i.status === 'uploading').length
    let slots = PARALLEL - running
    for (const it of this.items) {
      if (slots <= 0) break
      if (it.status === 'queued') {
        slots--
        void this.run(it)
      }
    }
  }

  private patch(it: UploadItem, p: Partial<UploadItem>, immediate = true) {
    Object.assign(it, p)
    // new object identity so React.memo/snapshot consumers see the change
    this.items = this.items.map((x) => (x.id === it.id ? { ...it } : x))
    this.notify(immediate)
  }

  retry(id: number) {
    const it = this.items.find((i) => i.id === id)
    if (!it || (it.status !== 'error' && it.status !== 'canceled')) return
    this.patch(it, { status: 'queued', error: undefined })
    this.pump()
  }

  /** Queues every failed file again; with canceled also those that were canceled. */
  retryAll(canceled = false) {
    this.items = this.items.map((i) =>
      i.status === 'error' || (canceled && i.status === 'canceled') ? { ...i, status: 'queued', error: undefined } : i,
    )
    this.notify()
    this.pump()
  }

  cancel(id: number) {
    const it = this.items.find((i) => i.id === id)
    if (!it) return
    if (it.status === 'queued') {
      this.patch(it, { status: 'canceled' })
    } else if (it.status === 'uploading') {
      this.patch(it, { status: 'canceled' })
      this.active.get(id)?.abort()
    }
    if (it.uploadId) void request<void>(`/uploads/${it.uploadId}`, { method: 'DELETE', quiet: true }).catch(() => {})
    if (it.uploadId) it.uploadId = undefined
  }

  cancelAll() {
    for (const it of [...this.items]) if (it.status === 'queued' || it.status === 'uploading') this.cancel(it.id)
  }

  /** Empties the list, failed files included; those still waiting or being sent stay. */
  clearFinished() {
    const left = this.items.filter((i) => i.status === 'queued' || i.status === 'uploading')
    for (const i of this.items) {
      // the part of a failed file that did arrive
      if (i.status === 'error' && i.uploadId) void request<void>(`/uploads/${i.uploadId}`, { method: 'DELETE', quiet: true }).catch(() => {})
    }
    this.items = left
    this.skippedNames = []
    if (this.items.length === 0) this.panelOpen = false
    this.notify()
  }

  get totals() {
    let total = 0
    let sent = 0
    let done = 0
    let failed = 0
    let activeCount = 0
    let canceled = 0
    for (const i of this.items) {
      if (i.status === 'canceled') {
        canceled++
        continue
      }
      total += i.size
      sent += i.status === 'done' || i.status === 'skipped' ? i.size : i.sent
      if (i.status === 'done' || i.status === 'skipped') done++
      if (i.status === 'error') failed++
      if (i.status === 'queued' || i.status === 'uploading') activeCount++
    }
    return { total, sent, done, failed, canceled, activeCount, count: this.items.length - canceled }
  }

  private scheduleInvalidate() {
    if (this.invalidateTimer) clearTimeout(this.invalidateTimer)
    this.invalidateTimer = setTimeout(() => {
      void this.qc?.invalidateQueries({ predicate: (q) => q.queryKey[0] !== 'me' && q.queryKey[0] !== 'formats' })
    }, 1200)
  }

  private async run(it: UploadItem) {
    const ctl = new AbortController()
    this.active.set(it.id, ctl)
    this.patch(it, { status: 'uploading', error: undefined })
    try {
      await this.transfer(it, ctl.signal)
    } catch (e) {
      if (ctl.signal.aborted || it.status === 'canceled') {
        // canceled by the user, status already set
      } else {
        this.patch(it, { status: 'error', error: errorMessage(e) })
      }
    } finally {
      this.active.delete(it.id)
      this.scheduleInvalidate()
      this.pump()
    }
  }

  private async transfer(it: UploadItem, signal: AbortSignal) {
    let offset = 0
    // resume an existing upload if we have one
    if (it.uploadId) {
      try {
        const st = await request<{ offset: number }>(`/uploads/${it.uploadId}`, { signal })
        offset = st.offset
      } catch (e) {
        if (signal.aborted) throw e
        it.uploadId = undefined
      }
    }
    if (!it.uploadId) {
      const rel = it.relativePath.includes('/') ? it.relativePath : undefined
      const init = await request<UploadInit>('/uploads', {
        method: 'POST',
        signal,
        body: {
          directory: it.directory,
          filename: it.file.name,
          size: it.size,
          relativePath: rel,
          modifiedAt: new Date(it.file.lastModified || Date.now()).toISOString(),
          conflict: it.conflict,
          dedupe: false,
        },
      })
      if (init.status === 'skipped') {
        this.patch(it, { status: 'skipped', note: 'skipped', sent: it.size })
        return
      }
      if (init.status === 'exists') {
        this.patch(it, { status: 'done', note: 'exists', sent: it.size })
        return
      }
      it.uploadId = init.uploadId
      it.chunkSize = init.chunkSize
      offset = init.offset ?? 0
    }
    const chunkSize = it.chunkSize ?? 8 * 1024 * 1024
    let retries = 0
    this.patch(it, { sent: offset, uploadId: it.uploadId, chunkSize }, false)
    while (offset < it.size) {
      const end = Math.min(offset + chunkSize, it.size)
      try {
        const base = offset
        const res = await this.putChunk(it, offset, end, signal, (loaded) => this.patch(it, { sent: base + loaded }, false))
        offset = res
        retries = 0
        this.patch(it, { sent: offset }, false)
      } catch (e) {
        if (signal.aborted) throw e
        if (e instanceof ApiError && e.status === 409) {
          const st = await request<{ offset: number }>(`/uploads/${it.uploadId}`, { signal })
          offset = st.offset
          continue
        }
        if (e instanceof ApiError && e.status >= 400 && e.status < 500 && e.status !== 429 && e.status !== 408) throw e
        if (++retries > MAX_RETRIES) throw e
        await sleep(Math.min(1000 * 2 ** retries, 15000), signal)
        try {
          const st = await request<{ offset: number }>(`/uploads/${it.uploadId}`, { signal })
          offset = st.offset
        } catch (e2) {
          if (signal.aborted) throw e2
        }
      }
    }
    await request(`/uploads/${it.uploadId}/complete`, { method: 'POST', signal })
    this.patch(it, { status: 'done', sent: it.size })
  }

  private putChunk(it: UploadItem, start: number, end: number, signal: AbortSignal, onProgress: (loaded: number) => void): Promise<number> {
    return new Promise<number>((resolve, reject) => {
      const xhr = new XMLHttpRequest()
      xhr.open('PUT', `${API}/uploads/${it.uploadId}`)
      xhr.withCredentials = true
      xhr.setRequestHeader('X-PhotoRack-Request', '1')
      xhr.setRequestHeader('Content-Type', 'application/octet-stream')
      xhr.setRequestHeader('Content-Range', contentRange({ start, end: end - 1 }, it.size))
      xhr.upload.onprogress = (ev) => onProgress(ev.loaded)
      xhr.onload = () => {
        if (xhr.status >= 200 && xhr.status < 300) {
          try {
            resolve((JSON.parse(xhr.responseText) as { offset: number }).offset)
          } catch {
            resolve(end)
          }
          return
        }
        let code = 'internal'
        let message = xhr.statusText
        try {
          const d = JSON.parse(xhr.responseText)
          code = d.error?.code ?? code
          message = d.error?.message ?? message
        } catch {
          /* not JSON */
        }
        const err = new ApiError(xhr.status, code, message)
        handleStatus(err)
        reject(err)
      }
      xhr.onerror = () => reject(new TypeError('network'))
      xhr.onabort = () => reject(new DOMException('aborted', 'AbortError'))
      signal.addEventListener('abort', () => xhr.abort(), { once: true })
      xhr.send(it.file.slice(start, end))
    })
  }
}

function sleep(ms: number, signal: AbortSignal) {
  return new Promise<void>((resolve, reject) => {
    const t = setTimeout(resolve, ms)
    signal.addEventListener('abort', () => {
      clearTimeout(t)
      reject(new DOMException('aborted', 'AbortError'))
    }, { once: true })
  })
}

export const uploads = new UploadManager()
export { parseError }
