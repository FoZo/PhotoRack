import { useInfiniteQuery } from '@tanstack/react-query'
import { useCallback, useEffect, useMemo, useRef, useState } from 'react'
import { Link, useNavigate, useParams } from 'react-router-dom'
import { api } from '../api/api'
import { errorMessage } from '../api/client'
import type { Folder, Vault, VaultFolder } from '../api/types'
import { EmptyState, ErrorState, PageBar, Segmented, Spinner } from '../components/common'
import { Icon } from '../components/Icon'
import { MediaSections } from '../components/MediaSections'
import { dateSections } from '../lib/dateSections'
import { Menu } from '../components/Menu'
import { useUploadTarget, useUploadUi } from '../components/UploadUi'
import { VaultImportDialog } from '../components/VaultImportDialog'
import { VaultPickers, type VaultPick } from '../components/VaultPickers'
import { useI18n } from '../i18n'
import { arrowNavigate } from '../lib/gridnav'
import { folderDragItem, mediaDragItem, type DragItem } from '../lib/dropTargets'
import { ALL_RIGHTS, NO_RIGHTS } from '../lib/rights'
import { formatCountdown, lockRemaining, vaultPhase, vaultRelative, vaultVirtual, vaultWritable, vjoin, vparent } from '../lib/vault'
import { dnd, useDragState, useDropZone, type DropHandler, type FilesHandler } from '../state/dnd'
import { useDialogs } from '../state/confirm'
import { useItemActions } from '../state/itemActions'
import type { VaultLightbox } from '../state/lightbox'
import { useStored } from '../state/prefs'
import { selection, useSelection } from '../state/selection'
import { useToast } from '../state/toast'
import { useVaultOps } from '../state/vaultOps'
import { useVaultActivity, vaultItemId, vaultMedia, vaultSession, vaultUrls } from '../state/vaultSession'
import { useVaults } from '../state/vaults'
import { useLongPress } from '../components/useLongPress'

const PAGE = 200
type Sort = 'name' | 'date' | 'size'
type Order = 'asc' | 'desc'
type TypeFilter = '' | 'image' | 'video'

export function VaultPage() {
  const params = useParams()
  const id = Number(params.id)
  const splat = params['*']
  const rel = splat ? `/${splat}` : '/'
  const vaults = useVaults()
  const { t } = useI18n()
  const vault = vaults.vaults.find((v) => v.id === id)
  if (!vaults.loaded) return <Spinner />
  if (!vault) return <EmptyState icon="warn" title={t('common.notFound')} text={t('common.notFoundText')} />
  if (vault.locked) return <LockedView vault={vault} />
  return <VaultView vault={vault} rel={rel} />
}

function LockedView({ vault }: { vault: Vault }) {
  const { t } = useI18n()
  const vaults = useVaults()
  const asked = useRef(false)
  useEffect(() => {
    if (asked.current) return
    asked.current = true
    vaults.requestUnlock(vault, { stay: true })
  }, [vault, vaults])
  return (
    <div className="page">
      <EmptyState icon="lock" title={t('vault.lockedViewTitle', { name: vault.name })} text={t('vault.lockedHint')}>
        <button className="btn primary" onClick={() => vaults.requestUnlock(vault, { stay: true })}>
          <Icon name="lock" size={16} /> {t('vault.unlock')}
        </button>
      </EmptyState>
    </div>
  )
}

/** "Locks in m:ss" indicator; resets whenever the vault is used. */
function VaultCountdown({ vault }: { vault: Vault }) {
  const { t } = useI18n()
  const vaults = useVaults()
  const act = useVaultActivity(vault.id)
  const [now, setNow] = useState(() => Date.now())
  useEffect(() => {
    const idn = setInterval(() => setNow(Date.now()), 1000)
    return () => clearInterval(idn)
  }, [])
  const left = act && vault.autoLockMinutes > 0 ? lockRemaining(act.unlockedAt, act.lastActivity, vault.autoLockMinutes, now) : null
  const handled = useRef(0)
  useEffect(() => {
    if (left !== 0 || !act || handled.current === act.lastActivity) return
    // the timer ran out: ask the server whether it really locked (it decides), then resync
    handled.current = act.lastActivity
    void vaults.refresh()
  }, [left, act, vaults])
  if (act && vault.autoLockMinutes === 0) {
    return (
      <span className="vault-timer" title={t('vault.timerHint')}>
        <Icon name="lock" size={14} /> {t('vault.locksOnLeave')}
      </span>
    )
  }
  if (left === null) return null
  return (
    <span className={`vault-timer${left < 60_000 ? ' soon' : ''}`} role="timer" aria-label={t('vault.locksIn', { t: formatCountdown(left) })} title={t('vault.timerHint')}>
      <Icon name="clock" size={14} /> {t('vault.locksIn', { t: formatCountdown(left) })}
    </span>
  )
}

function toFolder(vault: Vault, f: VaultFolder): Folder {
  return { path: vaultVirtual(vault.path, f.path), name: f.name, itemCount: f.itemCount, folderCount: 0, coverId: null, coverThumbVersion: null, modifiedAt: '', permission: 'write', shared: false, rights: ALL_RIGHTS }
}

const vaultHref = (id: number, rel: string) => `/vault/${id}${rel === '/' ? '' : rel.split('/').map((x) => (x ? `/${encodeURIComponent(x)}` : '')).join('')}`

function VaultCrumb({ vault, rel, name, current, onDrop, lock }: { vault: Vault; rel: string; name: string; current: boolean; onDrop: DropHandler; lock?: boolean }) {
  const { t } = useI18n()
  const zone = useDropZone({ path: vaultVirtual(vault.path, rel), rights: ALL_RIGHTS }, onDrop)
  const reason = zone.over?.state === 'no' && zone.over.reason ? t(`dnd.reason.${zone.over.reason}`) : undefined
  const cls = `crumb${current ? ' current' : ''}${zone.over ? ` drop-${zone.over.state}` : ''}`
  const body = <>{lock && <Icon name="lock" size={14} />} {name}</>
  return current ? (
    <span className={cls} aria-current="page" title={reason} {...zone.handlers}>{body}</span>
  ) : (
    <Link className={cls} to={vaultHref(vault.id, rel)} title={reason} draggable={false} {...zone.handlers}>{body}</Link>
  )
}

interface CardProps {
  vault: Vault
  f: VaultFolder
  writable: boolean
  selected: boolean
  selecting: boolean
  onDrop: DropHandler
  onFiles: FilesHandler
  onContextMenu: (e: React.MouseEvent, folder: Folder) => void
  children: React.ReactNode
}

function VaultFolderCard({ vault, f, writable, selected, selecting, onDrop, onFiles, onContextMenu, children }: CardProps) {
  const { t, tn } = useI18n()
  const folder = useMemo(() => toFolder(vault, f), [vault, f])
  const zone = useDropZone({ path: folder.path, rights: writable ? ALL_RIGHTS : NO_RIGHTS }, onDrop, onFiles)
  const drag = useDragState()
  const item = folderDragItem(folder, ALL_RIGHTS)
  const toggle = (shift: boolean) => selection.clickFolder(folder, { shift, toggle: true })
  const press = useLongPress(() => {
    if (item && !selection.hasFolder(folder.path)) toggle(false)
  })
  const reason = zone.over?.state === 'no' && zone.over.reason ? t(`dnd.reason.${zone.over.reason}`) : undefined
  const hint = zone.over?.state === 'ok' ? (zone.over.files ? t('folders.dropUpload') : drag?.copy ? t('folders.dropCopy') : t('folders.dropMove')) : reason
  const crel = vaultRelative(vault.path, folder.path)
  return (
    <div
      className={`folder-card${selected ? ' selected' : ''}${selecting ? ' selecting' : ''}${zone.over ? ` drop-${zone.over.state}` : ''}`}
      data-dropzone={folder.path}
      draggable={writable && !!item || undefined}
      onDragStart={
        item && writable
          ? (e) => {
              if (press.touching) {
                e.preventDefault()
                return
              }
              dnd.start(selection.hasFolder(folder.path) ? selection.dragItems() : [item], e)
            }
          : undefined
      }
      onDragEnd={() => dnd.end()}
      onPointerDown={press.handlers.onPointerDown}
      onPointerMove={press.handlers.onPointerMove}
      onPointerUp={press.handlers.onPointerUp}
      onPointerCancel={press.handlers.onPointerCancel}
      onPointerLeave={press.handlers.onPointerLeave}
      onContextMenu={(e) => {
        press.handlers.onContextMenu(e)
        if (!e.defaultPrevented && !press.touching) onContextMenu(e, folder)
      }}
      onClickCapture={press.handlers.onClickCapture}
      {...zone.handlers}
    >
      <Link
        to={vaultHref(vault.id, crel)}
        className="folder-link"
        aria-label={f.name}
        draggable={false}
        onClick={(e) => {
          if (e.shiftKey || e.ctrlKey || e.metaKey || selection.count > 0) {
            e.preventDefault()
            toggle(e.shiftKey)
          }
        }}
        onKeyDown={(e) => {
          if (e.key === ' ') {
            e.preventDefault()
            toggle(e.shiftKey)
          }
        }}
      >
        <div className="folder-cover">
          {f.coverId ? (
            <img src={`/api/v1/vaults/${vault.id}/items/${encodeURIComponent(f.coverId)}/thumb/sm?v=${encodeURIComponent(f.coverThumbVersion ?? '')}`} alt="" loading="lazy" draggable={false} />
          ) : (
            <Icon name="folder" size={40} />
          )}
        </div>
        <div className="folder-meta">
          <strong title={f.name}>{f.name}</strong>
          <span className="muted small-text">{tn('items', f.itemCount)}</span>
        </div>
      </Link>
      <button
        type="button"
        className="tile-check folder-check"
        role="checkbox"
        aria-checked={selected}
        aria-label={t('folders.selectFolder', { name: f.name })}
        onClick={(e) => {
          e.stopPropagation()
          toggle(e.shiftKey)
        }}
      >
        <Icon name="check" size={14} />
      </button>
      {hint && <span className={`drop-hint${zone.over?.state === 'no' ? ' no' : ''}`}>{hint}</span>}
      {children}
    </div>
  )
}

function VaultView({ vault, rel }: { vault: Vault; rel: string }) {
  const { t, tn, locale } = useI18n()
  const toast = useToast()
  const navigate = useNavigate()
  const vaults = useVaults()
  const upload = useUploadUi()
  const { prompt } = useDialogs()
  const actions = useItemActions()
  const ops = useVaultOps(vault)
  const sel = useSelection()
  const writable = vaultWritable(vault)
  const phase = vaultPhase(vault)
  const [sort, setSort] = useStored<Sort>('v_sort', 'date')
  const [order, setOrder] = useStored<Order>('v_order', 'desc')
  const [type, setType] = useStored<TypeFilter>('v_type', '')
  const [pick, setPick] = useState<VaultPick | null>(null)
  const [importing, setImporting] = useState(false)
  const urls = useMemo(() => vaultUrls(vault.id), [vault.id])

  const q = useInfiniteQuery({
    queryKey: ['vault', vault.id, 'browse', rel, sort, order, type],
    queryFn: ({ pageParam }) => api.vaultBrowse(vault.id, { path: rel, sort, order, type, offset: pageParam, limit: PAGE }),
    initialPageParam: 0,
    getNextPageParam: (last, all) => {
      const loaded = all.reduce((n, p) => n + p.media.length, 0)
      return loaded < last.total ? loaded : undefined
    },
    gcTime: 0,
    staleTime: 0,
  })
  const first = q.data?.pages[0]
  const media = useMemo(() => q.data?.pages.flatMap((p) => p.media.map(vaultMedia)) ?? [], [q.data])
  const folders = first?.folders

  useUploadTarget(writable ? vaultVirtual(vault.path, rel) : null)

  // the selection store works on virtual paths; tell it that it is inside this vault
  useEffect(() => {
    selection.setVault({ id: vault.id, path: vault.path, writable })
  }, [vault.id, vault.path, writable])
  useEffect(
    () => () => {
      selection.setVault(null)
      selection.setFolders([], NO_RIGHTS)
      selection.clear()
    },
    [],
  )
  useEffect(() => {
    selection.setFolders((folders ?? []).map((f) => toFolder(vault, f)), ALL_RIGHTS)
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [folders, vault.path])

  // image loads from the vault count as server activity (they reset its idle timer)
  useEffect(() => {
    const onLoad = (e: Event) => {
      const el = e.target
      if (el instanceof HTMLImageElement && el.src.includes(`/api/v1/vaults/${vault.id}/`)) vaultSession.touch(vault.id)
    }
    document.addEventListener('load', onLoad, true)
    return () => document.removeEventListener('load', onLoad, true)
  }, [vault.id])

  // user activity keeps the vault open: a cheap request resets the server's idle timer
  const lastPing = useRef(Date.now())
  useEffect(() => {
    const ping = () => {
      const now = Date.now()
      if (now - lastPing.current < 20_000 || document.visibilityState === 'hidden') return
      lastPing.current = now
      void api.vaultBrowse(vault.id, { path: '/', limit: 1 }).catch(() => undefined)
    }
    const evs = ['pointerdown', 'keydown', 'wheel', 'touchstart'] as const
    for (const ev of evs) window.addEventListener(ev, ping, { passive: true })
    return () => {
      for (const ev of evs) window.removeEventListener(ev, ping)
    }
  }, [vault.id])

  const go = useCallback((r: string) => navigate(vaultHref(vault.id, r)), [navigate, vault.id])
  useEffect(() => {
    const h = (e: KeyboardEvent) => {
      const tag = (e.target as HTMLElement)?.tagName
      if (tag === 'INPUT' || tag === 'TEXTAREA' || tag === 'SELECT' || document.querySelector('.lightbox, dialog[open]')) return
      if (rel === '/' || !((e.key === 'Backspace' && !e.ctrlKey && !e.metaKey && !e.altKey) || (e.key === 'ArrowUp' && e.altKey))) return
      e.preventDefault()
      go(vparent(rel))
    }
    window.addEventListener('keydown', h)
    return () => window.removeEventListener('keydown', h)
  }, [rel, go])

  const onDrop: DropHandler = (dest, items, copy) => {
    void ops.transfer(copy ? 'copy' : 'move', items, vaultRelative(vault.path, dest))
  }
  const onFiles: FilesHandler = (dt, dest) => upload.dropFiles(dt, dest)

  const newFolder = async () => {
    const name = await prompt({ title: t('folders.newFolder'), label: t('common.name'), confirmLabel: t('common.create') })
    if (!name) return
    try {
      await api.vaultMkdir(vault.id, vjoin(rel, name))
      await ops.refresh()
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }
  const renameFolder = async (f: Folder) => {
    const name = await prompt({ title: t('common.rename'), label: t('common.name'), initial: f.name, confirmLabel: t('common.rename') })
    if (!name || name === f.name) return
    try {
      await api.vaultRename(vault.id, vaultRelative(vault.path, f.path), name)
      await ops.refresh()
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }

  // menu entries for a set of entries; the same list serves the "..." button and the right-click menu
  const entryMenu = (entries: DragItem[], extra: import('../components/Menu').MenuItem[] = []) => {
    const n = entries.length
    return [
      ...(n === 1 ? extra : []),
      { label: t('common.download'), icon: 'download' as const, onClick: () => void ops.download(entries) },
      { label: n > 1 ? t('ctx.moveN', { n }) : t('folders.moveTo'), icon: 'move' as const, onClick: () => setPick({ kind: 'move', entries }), hidden: !writable },
      { label: n > 1 ? t('ctx.copyN', { n }) : t('folders.copyTo'), icon: 'copy' as const, onClick: () => setPick({ kind: 'copy', entries }), hidden: !writable },
      { label: t('vault.moveOut'), icon: 'external' as const, onClick: () => setPick({ kind: 'exportMove', entries }), hidden: !writable },
      { label: t('vault.copyOut'), icon: 'upload' as const, onClick: () => setPick({ kind: 'exportCopy', entries }), hidden: !writable },
      { label: n > 1 ? t('vault.deleteForeverN', { n }) : t('vault.deleteForever'), icon: 'trash' as const, danger: true, onClick: () => void ops.remove(entries), hidden: !writable },
    ]
  }
  const targetEntries = (item: DragItem | null, inSel: boolean) => (inSel ? selection.dragItems() : item ? [item] : [])

  const vlb = useMemo<VaultLightbox>(
    () => ({
      id: vault.id,
      writable,
      remove: (m) => ops.remove([mediaDragItem(m)!]),
      rename: async (m, name) => {
        try {
          const r = await api.vaultRename(vault.id, ops.rel(m.path ?? ''), name)
          await ops.refresh()
          return vaultVirtual(vault.path, r.path)
        } catch (e) {
          toast.error(errorMessage(e))
          return null
        }
      },
      edit: async (m, mode, o) => vaultMedia(await api.vaultEdit(vault.id, vaultItemId(m.id) ?? '', mode, o)),
      exportOut: (m, mode, dest) => ops.exportOut(mode, [mediaDragItem(m)!], dest),
      changed: () => void ops.refresh(),
    }),
    [vault.id, vault.path, writable, ops, toast],
  )

  const crumbs = first?.breadcrumbs ?? []
  const header = (
    <div className="folder-head">
      <nav className="crumbs" aria-label={t('folders.breadcrumbs')}>
        <VaultCrumb vault={vault} rel="/" name={vault.name} current={rel === '/'} onDrop={onDrop} lock />
        {crumbs
          .filter((b) => vaultRelative(vault.path, b.path) !== '/')
          .map((b, i, a) => (
            <span key={b.path} className="crumb-wrap">
              <Icon name="right" size={14} />
              <VaultCrumb vault={vault} rel={vaultRelative(vault.path, b.path)} name={b.name} current={i === a.length - 1} onDrop={onDrop} />
            </span>
          ))}
      </nav>
      {vault.job && (
        <div className={`banner ${vault.job.error ? 'danger' : 'info'}`} role="status">
          <Icon name={vault.job.error ? 'warn' : 'lock'} size={18} />
          <div className="grow">
            <strong>{vault.job.error ? t('vault.jobFailed') : vault.job.type === 'decrypt' ? t('vault.decrypting') : t('vault.encrypting')}</strong>
            {!vault.job.error && (
              <>
                <div className="progress thin" role="progressbar" aria-valuemin={0} aria-valuemax={100} aria-valuenow={Math.round(vault.job.progress * 100)}>
                  <div style={{ width: `${Math.round(vault.job.progress * 100)}%` }} />
                </div>
                <span className="small-text muted">{Math.round(vault.job.progress * 100)}% - {t('vault.readOnlyJob')}</span>
              </>
            )}
          </div>
        </div>
      )}
      {(vault.plaintextFound ?? 0) > 0 && phase === 'unlocked' && (
        <div className="banner warn" role="alert">
          <Icon name="warn" size={18} />
          <span className="grow">{t('vault.plaintext', { n: vault.plaintextFound ?? 0 })}</span>
          <button
            className="btn small primary"
            onClick={() =>
              void api
                .vaultEncryptPlaintext(vault.id)
                .then(() => vaults.refresh())
                .catch((e) => toast.error(errorMessage(e)))
            }
          >
            {t('vault.encryptNow')}
          </button>
        </div>
      )}
      {folders && folders.length > 0 && (
        <div className="folder-grid" onKeyDown={(e) => arrowNavigate(e, '.folder-link')}>
          {folders.map((f) => {
            const folder = toFolder(vault, f)
            const item = folderDragItem(folder, ALL_RIGHTS)
            const self: import('../components/Menu').MenuItem[] = [
              { label: t('common.rename'), icon: 'edit', onClick: () => void renameFolder(folder), hidden: !writable },
            ]
            return (
              <VaultFolderCard
                key={f.path}
                vault={vault}
                f={f}
                writable={writable}
                selected={sel.hasFolder(folder.path)}
                selecting={sel.count > 0}
                onDrop={onDrop}
                onFiles={onFiles}
                onContextMenu={(e) => actions.showMenu(e, entryMenu(targetEntries(item, sel.hasFolder(folder.path)), self))}
              >
                <div className="folder-menu">
                  <Menu label={f.name} items={entryMenu(item ? [item] : [], self)} />
                </div>
              </VaultFolderCard>
            )
          })}
        </div>
      )}
    </div>
  )

  return (
    <div className="page fill vault-page">
      <PageBar title={<><Icon name="lock" size={20} /> {rel === '/' ? vault.name : first?.name ?? vault.name}</>} subtitle={first ? tn('items', first.total) : undefined}>
        <VaultCountdown vault={vault} />
        {rel !== '/' && (
          <button className="btn small" onClick={() => go(vparent(rel))}>
            <Icon name="up" size={16} /> {t('folders.up')}
          </button>
        )}
        {writable && (
          <>
            <button className="btn small" onClick={() => void newFolder()}>
              <Icon name="folderPlus" size={16} /> {t('folders.newFolder')}
            </button>
            <button className="btn small" onClick={() => upload.pickFiles()}>
              <Icon name="upload" size={16} /> {t('folders.uploadHere')}
            </button>
            <button className="btn small" onClick={() => setImporting(true)}>
              <Icon name="lock" size={16} /> {t('vault.importFromLibrary')}
            </button>
          </>
        )}
        <Menu
          label={t('folders.thisFolder')}
          items={[
            { label: t('folders.downloadZip'), icon: 'download', onClick: () => void ops.download([{ path: vaultVirtual(vault.path, rel), name: vault.name, isDir: true, canMove: false, canRead: true, canDelete: false }]) },
            { label: t('upload.folderButton'), icon: 'upload', onClick: () => upload.pickFolder(), hidden: !writable },
            { label: t('vault.settings'), icon: 'settings', onClick: () => vaults.settingsFor(vault.id) },
          ]}
        />
        {rel === '/' && (
          <button className="icon-btn" onClick={() => vaults.settingsFor(vault.id)} aria-label={t('vault.settings')} title={t('vault.settings')}>
            <Icon name="settings" />
          </button>
        )}
        <button className="btn small primary" onClick={() => void vaults.lock(vault.id).then(() => toast.info(t('vault.lockedToast'))).catch((e) => toast.error(errorMessage(e)))}>
          <Icon name="lock" size={16} /> {t('vault.lockNow')}
        </button>
        <select aria-label={t('folders.sortBy')} value={sort} onChange={(e) => setSort(e.target.value as Sort)}>
          <option value="date">{t('common.date')}</option>
          <option value="name">{t('common.name')}</option>
          <option value="size">{t('common.size')}</option>
        </select>
        <button className="icon-btn" onClick={() => setOrder(order === 'asc' ? 'desc' : 'asc')} aria-label={order === 'asc' ? t('common.ascending') : t('common.descending')} title={order === 'asc' ? t('common.ascending') : t('common.descending')}>
          <Icon name={order === 'asc' ? 'up' : 'down'} />
        </button>
        <Segmented
          label={t('timeline.type')}
          value={type}
          onChange={setType}
          options={[
            { value: '', label: t('common.all') },
            { value: 'image', label: t('common.photos') },
            { value: 'video', label: t('common.videos') },
          ]}
        />
      </PageBar>
      <div className="folders-main">
        {q.isLoading ? (
          <Spinner />
        ) : q.isError ? (
          <ErrorState error={q.error} onRetry={() => void q.refetch()} />
        ) : (
          <MediaSections
            draggable={writable}
            urls={urls}
            sections={sort === 'date' ? dateSections(media, locale) : [{ key: 'vault', level: 'plain', items: media, count: media.length }]}
            header={header}
            lightbox={{ vault: vlb }}
            contextMenu={(m, e) => {
              const item = mediaDragItem(m)
              actions.showMenu(e, entryMenu(targetEntries(item, sel.has(m.id))))
            }}
            onEndReached={() => {
              if (q.hasNextPage && !q.isFetchingNextPage) void q.fetchNextPage()
            }}
            loadMore={async (offset) => (await api.vaultBrowse(vault.id, { path: rel, sort, order, type, offset, limit: PAGE })).media.map(vaultMedia)}
            footer={q.isFetchingNextPage ? <Spinner /> : undefined}
            empty={
              first && first.folders.length === 0 ? (
                <EmptyState icon="lock" title={t('vault.emptyTitle')} text={writable ? t('vault.emptyText') : t('vault.emptyBusy')} />
              ) : undefined
            }
          />
        )}
      </div>
      <VaultPickers vault={vault} pick={pick} onClose={() => setPick(null)} />
      {importing && (
        <VaultImportDialog
          vaultName={vault.name}
          onClose={() => setImporting(false)}
          onImport={async (paths, mode) => {
            await ops.importIn(paths, mode, rel)
          }}
        />
      )}
    </div>
  )
}
