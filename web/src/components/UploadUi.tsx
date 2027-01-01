import { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState, type ReactNode } from 'react'
import { useSyncExternalStore } from 'react'
import { useQueryClient } from '@tanstack/react-query'
import type { ConflictPolicy } from '../api/types'
import { useI18n } from '../i18n'
import { filterSupported, type Candidate } from '../lib/chunks'
import { collectFromDataTransfer, collectFromInput } from '../lib/dropped'
import { formatBytes } from '../lib/format'
import { useFormats } from '../state/auth'
import { useStored } from '../state/prefs'
import { useToast } from '../state/toast'
import { uploads } from '../state/upload'
import { Dialog } from './Dialog'
import { FolderPicker } from './FolderPicker'
import { Icon } from './Icon'

interface Api {
  pickFiles: () => void
  pickFolder: () => void
  /** Sets the folder that uploads go to by default (null = personal root). */
  setTarget: (path: string | null) => void
  /** Files/folders dropped onto a specific folder: opens the upload dialog with that folder as target. */
  dropFiles: (dt: DataTransfer, dest: string) => void
}

const Ctx = createContext<Api | null>(null)

export function useUploadUi(): Api {
  const v = useContext(Ctx)
  if (!v) throw new Error('UploadUiProvider missing')
  return v
}

/** Registers the current folder as the default upload target while the component is mounted. */
export function useUploadTarget(path: string | null) {
  const { setTarget } = useUploadUi()
  useEffect(() => {
    setTarget(path)
    return () => setTarget(null)
  }, [path, setTarget])
}

interface Pending {
  accepted: Candidate[]
  skipped: Candidate[]
  /** Folder the files were dropped on; overrides the page's default target. */
  target?: string
}

export function UploadUiProvider({ children }: { children: ReactNode }) {
  const { t, tn } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const formats = useFormats()
  const fileInput = useRef<HTMLInputElement>(null)
  const dirInput = useRef<HTMLInputElement>(null)
  const [target, setTargetState] = useState<string | null>(null)
  const [pending, setPending] = useState<Pending | null>(null)
  const [dragging, setDragging] = useState(false)
  // a folder card or tree node under the pointer shows its own highlight instead of the page overlay
  const [onZone, setOnZone] = useState(false)
  const supported = useMemo(() => new Set((formats.data?.categories ?? []).flatMap((c) => c.extensions.map((e) => e.toLowerCase()))), [formats.data])

  useEffect(() => uploads.setQueryClient(qc), [qc])

  // moving around the site does not touch the uploads; closing or reloading the tab ends them, so the browser asks first
  useEffect(() => {
    const ask = (e: BeforeUnloadEvent) => {
      if (uploads.totals.activeCount > 0) e.preventDefault()
    }
    window.addEventListener('beforeunload', ask)
    return () => window.removeEventListener('beforeunload', ask)
  }, [])

  const offer = useCallback(
    (cands: Candidate[], dest?: string) => {
      if (cands.length === 0) return
      if (supported.size === 0) {
        toast.error(t('upload.formatsUnavailable'))
        return
      }
      setPending({ ...filterSupported(cands, supported), target: dest })
    },
    [supported, toast, t],
  )

  // drag and drop anywhere
  useEffect(() => {
    let depth = 0
    const hasFiles = (e: DragEvent) => Array.from(e.dataTransfer?.types ?? []).includes('Files')
    const enter = (e: DragEvent) => {
      if (!hasFiles(e)) return
      depth++
      setDragging(true)
    }
    const leave = (e: DragEvent) => {
      if (!hasFiles(e)) return
      depth = Math.max(0, depth - 1)
      if (depth === 0) setDragging(false)
    }
    const over = (e: DragEvent) => {
      if (!hasFiles(e)) return
      e.preventDefault()
      setOnZone(!!(e.target as Element | null)?.closest?.('[data-dropzone]'))
    }
    // folder targets stop the event before the bubble phase, so the overlay is reset on capture
    const dropCapture = () => {
      depth = 0
      setDragging(false)
      setOnZone(false)
    }
    const drop = (e: DragEvent) => {
      if (!hasFiles(e)) return
      e.preventDefault()
      depth = 0
      setDragging(false)
      if (e.dataTransfer) void collectFromDataTransfer(e.dataTransfer).then(offer)
    }
    window.addEventListener('dragenter', enter)
    window.addEventListener('dragleave', leave)
    window.addEventListener('dragover', over)
    window.addEventListener('drop', dropCapture, true)
    window.addEventListener('drop', drop)
    return () => {
      window.removeEventListener('dragenter', enter)
      window.removeEventListener('dragleave', leave)
      window.removeEventListener('dragover', over)
      window.removeEventListener('drop', dropCapture, true)
      window.removeEventListener('drop', drop)
    }
  }, [offer])

  const offerRef = useRef(offer)
  offerRef.current = offer
  const api = useMemo<Api>(
    () => ({
      pickFiles: () => fileInput.current?.click(),
      pickFolder: () => dirInput.current?.click(),
      setTarget: setTargetState,
      dropFiles: (dt, dest) => void collectFromDataTransfer(dt).then((c) => offerRef.current(c, dest)),
    }),
    [],
  )

  return (
    <Ctx.Provider value={api}>
      {children}
      <input
        ref={fileInput}
        type="file"
        multiple
        hidden
        aria-hidden="true"
        tabIndex={-1}
        onChange={(e) => {
          offer(collectFromInput(e.target.files))
          e.target.value = ''
        }}
      />
      <input
        ref={dirInput}
        type="file"
        hidden
        aria-hidden="true"
        tabIndex={-1}
        // @ts-expect-error non-standard attribute supported by all major browsers
        webkitdirectory=""
        onChange={(e) => {
          offer(collectFromInput(e.target.files))
          e.target.value = ''
        }}
      />
      {dragging && !onZone && (
        <div className="drop-overlay" aria-hidden="true">
          <div>
            <Icon name="upload" size={48} />
            <p>{t('upload.dropHint')}</p>
          </div>
        </div>
      )}
      {pending && (
        <UploadConfirm
          pending={pending}
          defaultTarget={pending.target ?? target ?? '/personal'}
          onCancel={() => setPending(null)}
          onStart={(dir, conflict) => {
            uploads.enqueue(pending.accepted, dir, conflict, pending.skipped.map((s) => s.relativePath))
            if (pending.accepted.length === 0) toast.info(tn('upload.allSkipped', pending.skipped.length))
            setPending(null)
          }}
        />
      )}
    </Ctx.Provider>
  )
}

function UploadConfirm({ pending, defaultTarget, onCancel, onStart }: { pending: Pending; defaultTarget: string; onCancel: () => void; onStart: (dir: string, c: ConflictPolicy) => void }) {
  const { t, tn } = useI18n()
  const [dir, setDir] = useState(defaultTarget)
  const [conflict, setConflict] = useStored<ConflictPolicy>('upload_conflict', 'rename')
  const [picking, setPicking] = useState(false)
  const total = pending.accepted.reduce((n, c) => n + c.file.size, 0)
  const hasFolders = pending.accepted.some((c) => c.relativePath.includes('/'))
  return (
    <>
      <Dialog
        open={!picking}
        onClose={onCancel}
        title={t('upload.title')}
        footer={
          <>
            <button className="btn" onClick={onCancel}>
              {t('common.cancel')}
            </button>
            <button className="btn primary" disabled={pending.accepted.length === 0} onClick={() => onStart(dir, conflict)}>
              <Icon name="upload" size={16} /> {t('upload.start')}
            </button>
          </>
        }
      >
        <div className="stack">
          <p>
            <strong>{tn('upload.files', pending.accepted.length)}</strong> ({formatBytes(total)})
            {hasFolders && ` - ${t('upload.keepsStructure')}`}
          </p>
          {pending.skipped.length > 0 && (
            <details className="skipped">
              <summary>{tn('upload.skipped', pending.skipped.length)}</summary>
              <ul className="small-text">
                {pending.skipped.slice(0, 50).map((s, i) => (
                  <li key={i}>{s.relativePath}</li>
                ))}
                {pending.skipped.length > 50 && <li>...</li>}
              </ul>
            </details>
          )}
          <div className="field">
            <span>{t('upload.target')}</span>
            <div className="row">
              <code className="grow target-path">{dir}</code>
              <button className="btn small" onClick={() => setPicking(true)}>
                {t('upload.chooseFolder')}
              </button>
            </div>
          </div>
          <label className="field">
            <span>{t('upload.conflict')}</span>
            <select value={conflict} onChange={(e) => setConflict(e.target.value as ConflictPolicy)}>
              <option value="rename">{t('upload.conflictRename')}</option>
              <option value="skip">{t('upload.conflictSkip')}</option>
              <option value="overwrite">{t('upload.conflictOverwrite')}</option>
            </select>
          </label>
        </div>
      </Dialog>
      {picking && (
        <FolderPicker
          title={t('upload.chooseFolder')}
          confirmLabel={t('upload.useFolder')}
          initialPath={dir}
          onClose={() => setPicking(false)}
          onPick={(p) => {
            setDir(p)
            setPicking(false)
          }}
        />
      )}
    </>
  )
}

export function UploadPanel() {
  const { t, tn } = useI18n()
  useSyncExternalStore(uploads.subscribe, uploads.getVersion)
  const [collapsed, setCollapsed] = useState(false)
  if (!uploads.panelOpen) return null
  const tot = uploads.totals
  const pct = tot.total > 0 ? Math.round((tot.sent / tot.total) * 100) : 100
  const busy = tot.activeCount > 0
  return (
    <section className="upload-panel" aria-label={t('upload.panel')}>
      <header>
        <strong className="grow">
          {busy ? t('upload.uploading', { done: tot.done, count: tot.count }) : t('upload.finished', { done: tot.done, count: tot.count })}
        </strong>
        <span className="muted small-text">{formatBytes(tot.sent)} / {formatBytes(tot.total)}</span>
        <button className="icon-btn" onClick={() => setCollapsed(!collapsed)} aria-label={collapsed ? t('upload.expand') : t('upload.collapse')} title={collapsed ? t('upload.expand') : t('upload.collapse')}>
          <Icon name={collapsed ? 'up' : 'down'} size={18} />
        </button>
        {/* no X while files are being sent: it reads as "hide", and stopping everything has its own labelled button */}
        {!busy && (
          <button className="icon-btn" onClick={() => uploads.clearFinished()} aria-label={t('common.close')} title={t('common.close')}>
            <Icon name="close" size={18} />
          </button>
        )}
      </header>
      <div className="progress" role="progressbar" aria-valuenow={pct} aria-valuemin={0} aria-valuemax={100}>
        <div style={{ width: `${pct}%` }} />
      </div>
      {!collapsed && (
        <>
          <ul className="upload-list">
            {uploads.items.map((it) => (
              <li key={it.id} className={it.status}>
                <div className="grow">
                  <div className="upload-name" title={it.relativePath}>{it.relativePath}</div>
                  <div className="small-text muted">
                    {it.status === 'uploading' && `${formatBytes(it.sent)} / ${formatBytes(it.size)}`}
                    {it.status === 'queued' && t('upload.queued')}
                    {it.status === 'done' && (it.note === 'exists' ? t('upload.exists') : t('upload.done'))}
                    {it.status === 'skipped' && t('upload.skippedConflict')}
                    {it.status === 'canceled' && t('upload.canceled')}
                    {it.status === 'error' && <span className="err">{it.error}</span>}
                  </div>
                  {it.status === 'uploading' && (
                    <div className="progress thin"><div style={{ width: `${it.size ? (it.sent / it.size) * 100 : 100}%` }} /></div>
                  )}
                </div>
                {(it.status === 'error' || it.status === 'canceled') && (
                  <button className="btn small" onClick={() => uploads.retry(it.id)}>{t('common.retry')}</button>
                )}
                {(it.status === 'queued' || it.status === 'uploading') && (
                  <button className="icon-btn" onClick={() => uploads.cancel(it.id)} aria-label={t('common.cancel')} title={t('common.cancel')}>
                    <Icon name="close" size={16} />
                  </button>
                )}
                {it.status === 'done' && <Icon name="check" size={16} className="ok" />}
              </li>
            ))}
          </ul>
          {uploads.skippedNames.length > 0 && (
            <details className="skipped">
              <summary>{tn('upload.skipped', uploads.skippedNames.length)}</summary>
              <ul className="small-text">
                {uploads.skippedNames.slice(0, 100).map((s, i) => <li key={i}>{s}</li>)}
              </ul>
            </details>
          )}
          <footer>
            {tot.failed > 0 && <button className="btn small" onClick={() => uploads.retryAll()}>{t('upload.retryFailed')}</button>}
            {tot.canceled > 0 && <button className="btn small" onClick={() => uploads.retryAll(true)}>{t('upload.retryAll')}</button>}
            {busy && <button className="btn small" onClick={() => uploads.cancelAll()}>{t('upload.cancelAll')}</button>}
            {!busy && <button className="btn small" onClick={() => uploads.clearFinished()}>{t('upload.clear')}</button>}
          </footer>
        </>
      )}
    </section>
  )
}
