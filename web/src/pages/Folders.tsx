import { useInfiniteQuery } from '@tanstack/react-query'
import { useCallback, useEffect, useMemo, useRef, useState } from 'react'
import { useNavigate, useSearchParams } from 'react-router-dom'
import { api, type Order, type Sort, type TypeFilter } from '../api/api'
import { ApiError, errorMessage } from '../api/client'
import type { Folder } from '../api/types'
import { EmptyState, ErrorState, PageBar, Segmented, Spinner } from '../components/common'
import { Crumb, FolderCard } from '../components/FolderCard'
import { FolderTree } from '../components/FolderTree'
import { Icon } from '../components/Icon'
import { MediaSections, type Section } from '../components/MediaSections'
import { Menu, type MenuItem } from '../components/Menu'
import { ShareDialog } from '../components/ShareDialog'
import { useUploadTarget, useUploadUi } from '../components/UploadUi'
import { useI18n } from '../i18n'
import { startDownload } from '../lib/clipboard'
import { folderDragItem, isRealFolder, validateDrop, type DragItem } from '../lib/dropTargets'
import { arrowNavigate } from '../lib/gridnav'
import { dateSections } from '../lib/dateSections'
import { baseName, joinPath, parentPath } from '../lib/format'
import { useDialogs } from '../state/confirm'
import { NO_RIGHTS, rightsOf } from '../lib/rights'
import { fileClipboard, useFileClipboard } from '../state/fileClipboard'
import { selection, useSelection } from '../state/selection'
import { useStored } from '../state/prefs'
import { useItemActions } from '../state/itemActions'
import { useRefreshAll } from '../state/refresh'
import { useVaults } from '../state/vaults'
import { useMe } from '../state/auth'
import { useToast } from '../state/toast'
import { useTransfer } from '../state/transfer'

const PAGE = 200

function depth(p: string) {
  return p.split('/').filter(Boolean).length
}

export function FoldersPage() {
  const { t, tn, locale } = useI18n()
  const [params, setParams] = useSearchParams()
  const path = params.get('path') || '/'
  const toast = useToast()
  const { prompt } = useDialogs()
  const refresh = useRefreshAll()
  const upload = useUploadUi()
  const actions = useItemActions()
  const vaults = useVaults()
  const navigate = useNavigate()
  const me = useMe()
  const [sort, setSort] = useStored<Sort>('f_sort', 'date')
  const [order, setOrder] = useStored<Order>('f_order', 'desc')
  const [type, setType] = useStored<TypeFilter>('f_type', '')
  const [withSub, setWithSub] = useStored<boolean>('f_sub', false)
  // the root lists only the virtual top folders: there is no tree to flatten
  const recursive = withSub && path !== '/'
  const [sharing, setSharing] = useState<{ path: string; name: string } | null>(null)

  const q = useInfiniteQuery({
    queryKey: ['browse', path, sort, order, type, recursive],
    queryFn: ({ pageParam }) => api.browse({ path, sort, order, type, recursive, offset: pageParam, limit: PAGE }),
    initialPageParam: 0,
    getNextPageParam: (last, all) => {
      const loaded = all.reduce((n, p) => n + p.media.length, 0)
      return loaded < last.total ? loaded : undefined
    },
  })
  const first = q.data?.pages[0]
  const media = useMemo(() => q.data?.pages.flatMap((p) => p.media) ?? [], [q.data])
  // sorted by date, the media are grouped under month and day headings as in the timeline
  const sections = useMemo<Section[]>(
    () => (sort === 'date' ? dateSections(media, locale) : [{ key: 'folder', level: 'plain', items: media, count: media.length }]),
    [media, sort, locale],
  )
  const myRights = rightsOf(first)
  const locked = first?.permission === 'none'
  const writable = !!first && myRights.create && depth(path) >= 1 && path !== '/with-me'
  const [treeOpen, setTreeOpen] = useStored<boolean>('f_tree', window.innerWidth > 900)
  const transfer = useTransfer()
  const sel = useSelection()
  const clip = useFileClipboard()
  const onDrop = (dest: string, items: DragItem[], copy: boolean) => {
    // dropping on a vault encrypts the items into it
    const v = vaults.vaultAt(dest)
    if (v) {
      if (v.locked) {
        vaults.requestUnlock(v, { onUnlocked: () => undefined, stay: true })
        return
      }
      const into = dest === v.path ? undefined : dest.slice(v.path.length)
      void api.vaultImport(v.id, items.map((i) => i.path), copy ? 'copy' : 'move', into).then(
        async (r) => {
          const failed = r.results.filter((x) => x.error).length
          if (failed) toast.error(tn('dnd.failed', failed))
          else toast.success(`${t('vault.imported')}: ${tn('items', r.results.length)}`)
          selection.clear()
          await refresh()
          await vaults.refresh()
        },
        (e) => toast.error(errorMessage(e)),
      )
      return
    }
    void transfer(copy ? 'copy' : 'move', items, dest).then((done) => {
      // a transferred selection is consumed
      if (done > 0 && items.some((i) => (i.isDir ? selection.hasFolder(i.path) : selection.items.some((m) => m.path === i.path)))) selection.clear()
    })
  }
  const onFiles = (dt: DataTransfer, dest: string) => upload.dropFiles(dt, dest)
  useUploadTarget(writable ? path : null)

  // folders of this listing are selectable together with the media
  const folders = first?.folders
  useEffect(() => {
    selection.setFolders(folders ?? [], myRights)
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [folders, myRights.move])
  useEffect(() => () => selection.setFolders([], NO_RIGHTS), [])

  const pasteHere = useCallback(() => {
    const c = fileClipboard.value
    if (!c) return
    const dest = { path, rights: myRights, traverseOnly: locked }
    const res = validateDrop(c.items, dest, c.mode === 'copy')
    if (!res.ok) {
      toast.error(res.reason === 'noCreate' || res.reason === 'virtualRoot' || res.reason === 'traverseOnly' ? t('dnd.pasteNoWrite') : t(`dnd.reason.${res.reason}`))
      return
    }
    void transfer(c.mode === 'cut' ? 'move' : 'copy', res.items, path, { destRights: myRights }).then((done) => {
      if (done > 0 && c.mode === 'cut') fileClipboard.clear()
    })
  }, [path, myRights, locked, transfer, toast, t])
  const pasteRef = useRef(pasteHere)
  pasteRef.current = pasteHere

  // Ctrl+X / Ctrl+C put the selection on the in-app clipboard, Ctrl+V pastes it into the open folder
  useEffect(() => {
    const h = (e: KeyboardEvent) => {
      if (!(e.ctrlKey || e.metaKey) || e.altKey || e.shiftKey) return
      const key = e.key.toLowerCase()
      if (key !== 'x' && key !== 'c' && key !== 'v') return
      const el = e.target as HTMLElement | null
      const tag = el?.tagName
      if (tag === 'INPUT' || tag === 'TEXTAREA' || tag === 'SELECT' || el?.isContentEditable || document.querySelector('.lightbox, dialog[open]')) return
      if (key === 'v') {
        if (!fileClipboard.value) return
        e.preventDefault()
        pasteRef.current()
        return
      }
      if (window.getSelection()?.toString()) return
      const items = selection.dragItems()
      if (items.length === 0) return
      e.preventDefault()
      if (key === 'x') {
        if (!items.every((i) => i.canMove)) {
          toast.error(t('dnd.cutDenied'))
          return
        }
        fileClipboard.set('cut', items)
        toast.info(tn('dnd.cut', items.length))
      } else {
        if (!items.every((i) => i.canRead)) {
          toast.error(t('dnd.cutDenied'))
          return
        }
        fileClipboard.set('copy', items)
        toast.info(tn('dnd.copiedClip', items.length))
      }
    }
    window.addEventListener('keydown', h)
    return () => window.removeEventListener('keydown', h)
  }, [toast, t, tn])

  const go = (p: string) => setParams(p === '/' ? {} : { path: p })

  // Backspace or Alt+Up goes to the parent folder
  useEffect(() => {
    const h = (e: KeyboardEvent) => {
      const tag = (e.target as HTMLElement)?.tagName
      if (tag === 'INPUT' || tag === 'TEXTAREA' || tag === 'SELECT' || document.querySelector('.lightbox, dialog[open]')) return
      if (path === '/' || !((e.key === 'Backspace' && !e.ctrlKey && !e.metaKey && !e.altKey) || (e.key === 'ArrowUp' && e.altKey))) return
      e.preventDefault()
      go(parentPath(path))
    }
    window.addEventListener('keydown', h)
    return () => window.removeEventListener('keydown', h)
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [path])

  const newFolder = async () => {
    const name = await prompt({ title: t('folders.newFolder'), label: t('common.name'), confirmLabel: t('common.create') })
    if (!name) return
    try {
      await api.mkdir(joinPath(path, name))
      await refresh()
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }
  const renameFolder = async (f: Folder) => {
    const name = await prompt({ title: t('common.rename'), label: t('common.name'), initial: f.name, confirmLabel: t('common.rename') })
    if (!name || name === f.name) return
    try {
      await api.rename(f.path, name)
      await refresh()
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }
  const deleteFolder = async (f: Folder) => {
    const item = folderDragItem(f, myRights)
    if (item) await actions.remove([item])
  }
  const zip = async (p: string) => {
    try {
      toast.info(t('folders.zipStarted'))
      startDownload((await api.download([p])).url)
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }
  const pickFor = (f: Folder, mode: 'move' | 'copy') => {
    const item = folderDragItem(f, myRights)
    if (item) actions.pick(mode, [item])
  }
  // folders that can be turned into a vault: real folders of the own personal space, not vaults already
  const canLock = (f: Pick<Folder, 'path' | 'vault'>) => f.path.startsWith('/personal/') && !f.vault && isRealFolder(f.path) && !vaults.vaultAt(f.path)
  const folderParts = (f: Folder): { extras: MenuItem[]; rest: MenuItem[] } => {
    const fr = rightsOf(f)
    const real = isRealFolder(f.path)
    const own = vaults.vaults.find((v) => v.id === f.vault?.id)
    if (f.vault) {
      return {
        extras: [
          { label: t('vault.open'), icon: 'lock', onClick: () => (own ? vaults.open(own) : toast.info(t('vault.foreignHint'))) },
          { label: t('vault.lockNow'), icon: 'lock', onClick: () => void vaults.lock(f.vault!.id).catch((e) => toast.error(errorMessage(e))), hidden: !own || own.locked },
          { label: t('vault.settings'), icon: 'settings', onClick: () => vaults.settingsFor(f.vault!.id), hidden: !own || own.locked },
          ...actions.folderItems(f),
        ],
        rest: [],
      }
    }
    return {
      extras: [
        ...actions.folderItems(f),
        { label: t('common.share'), icon: 'share', onClick: () => setSharing({ path: f.path, name: f.name }), hidden: !fr.share || !real },
        { label: t('common.rename'), icon: 'edit', onClick: () => void renameFolder(f), hidden: !myRights.move || !real },
        { label: t('vault.lockFolder'), icon: 'lock', onClick: () => vaults.createFor(f.path, f.name), hidden: !canLock(f) },
      ],
      rest: [
        { label: t('common.download'), icon: 'download', onClick: () => void zip(f.path), hidden: depth(f.path) < 1 || !fr.read },
        { label: t('folders.moveTo'), icon: 'move', onClick: () => pickFor(f, 'move'), hidden: !myRights.move || !real },
        { label: t('folders.copyTo'), icon: 'copy', onClick: () => pickFor(f, 'copy'), hidden: !fr.read || !real || f.permission === 'none' },
        { label: t('common.delete'), icon: 'trash' as const, danger: true, onClick: () => void deleteFolder(f), hidden: !myRights.delete || !real },
      ],
    }
  }
  const folderMenu = (f: Folder): MenuItem[] => {
    const p = folderParts(f)
    return [...p.extras, ...p.rest]
  }
  const cutPaths = clip?.mode === 'cut' ? new Set(clip.items.map((i) => i.path)) : null

  const isRoot = path === '/'
  // another user's private space (full access): always say whose files these are
  const foreignOwner = /^\/users\/([^/]+)/.exec(path)?.[1]
  const foreignUser = foreignOwner && foreignOwner !== me.data?.user.username ? foreignOwner : null

  // a path inside an unlocked vault is served by the vault API: continue there
  useEffect(() => {
    const e = q.error
    if (e instanceof ApiError && e.code === 'use_vault_api') {
      const v = vaults.vaultAt(path)
      const id = (e.body?.vaultId as number | undefined) ?? v?.id
      if (id !== undefined) {
        const rel = v && path.length > v.path.length ? path.slice(v.path.length) : ''
        navigate(`/vault/${id}${rel.split('/').map((x) => (x ? '/' + encodeURIComponent(x) : '')).join('')}`, { replace: true })
      }
    }
  }, [q.error, vaults, path, navigate])
  const title = isRoot ? t('nav.folders') : first?.name ?? baseName(path)

  // New folder, upload and the folder's own actions: all in the "..." menu at the right end of the bar.
  const folderMenuOpen = !isRoot && path !== '/with-me' && !locked
  const folderActions: MenuItem[] = [
    { label: t('folders.newFolder'), icon: 'folderPlus', onClick: () => void newFolder(), hidden: !writable },
    { label: t('folders.uploadHere'), icon: 'upload', onClick: () => upload.pickFiles(), hidden: !writable },
    { label: t('upload.folderButton'), icon: 'upload', onClick: () => upload.pickFolder(), hidden: !writable || !folderMenuOpen },
    { label: t('folders.downloadZip'), icon: 'download', onClick: () => void zip(path), hidden: !folderMenuOpen || !myRights.read },
    { label: t('common.share'), icon: 'share', onClick: () => setSharing({ path, name: title }), hidden: !folderMenuOpen || !myRights.share || path.startsWith('/with-me') || depth(path) < 2 },
    { label: t('vault.lockFolder'), icon: 'lock', onClick: () => vaults.createFor(path, title), hidden: !folderMenuOpen || !canLock({ path, vault: null }) },
  ]

  const header = (
    <div className="folder-head">
      {foreignUser && (
        <div className="banner warn" role="note">
          <Icon name="eye" size={18} /> <span>{t('fa.browsingOther', { user: first?.breadcrumbs?.find((b) => b.path === `/users/${foreignUser}`)?.name ?? foreignUser })}</span>
        </div>
      )}
      {first && first.folders.length > 0 && (
        <div className="folder-grid" onKeyDown={(e) => arrowNavigate(e, '.folder-link')}>
          {first.folders.map((f) => {
            const item = folderDragItem(f, myRights)
            return (
              <FolderCard
                key={f.path}
                f={f}
                parentRights={myRights}
                selected={sel.hasFolder(f.path)}
                selecting={sel.count > 0}
                cut={!!cutPaths?.has(f.path)}
                onDrop={onDrop}
                onFiles={onFiles}
                onContextMenu={(e) => (f.vault || !item ? actions.showMenu(e, folderMenu(f)) : actions.menu(e, item, folderParts(f).extras))}
              >
                <div className="folder-menu">
                  <Menu label={f.name} items={folderMenu(f)} />
                </div>
              </FolderCard>
            )
          })}
        </div>
      )}
    </div>
  )

  return (
    <div className="page fill">
      <PageBar
        title={title}
        subtitle={first && !isRoot && !locked ? tn('items', first.total) : undefined}
        lead={
          <>
            <button className={`icon-btn${treeOpen ? ' on' : ''}`} aria-pressed={treeOpen} onClick={() => setTreeOpen(!treeOpen)} aria-label={t('folders.toggleTree')} title={t('folders.toggleTree')}>
              <Icon name="menu" />
            </button>
            <nav className="crumbs" aria-label={t('folders.breadcrumbs')}>
              <Crumb path="/" name={t('nav.folders')} current={isRoot} onDrop={onDrop} onFiles={onFiles} />
              {(first?.breadcrumbs ?? []).map((b, i, a) => (
                <span key={b.path} className="crumb-wrap">
                  <Icon name="right" size={14} />
                  <Crumb path={b.path} name={b.name} current={i === a.length - 1} onDrop={onDrop} onFiles={onFiles} />
                </span>
              ))}
            </nav>
          </>
        }
      >
        {clip && writable && (
          <button className="btn small" onClick={pasteHere} title={clip.mode === 'cut' ? t('common.move') : t('common.copy')}>
            <Icon name={clip.mode === 'cut' ? 'move' : 'copy'} size={16} /> {t('dnd.pasteCount', { n: clip.items.length })}
          </button>
        )}
        {!isRoot && !locked && (
          <>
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
            <div className="segmented">
              <button className={withSub ? 'active' : ''} aria-pressed={withSub} onClick={() => setWithSub(!withSub)} title={t('folders.withSubfoldersHint')}>
                {t('folders.withSubfolders')}
              </button>
            </div>
          </>
        )}
        {folderActions.some((a) => !a.hidden) && <Menu label={t('folders.thisFolder')} items={folderActions} />}
      </PageBar>
      <div className="folders-layout">
      {treeOpen && (
        <aside className="tree-panel" aria-label={t('folders.tree')}>
          <FolderTree root="/" selected={path} onSelect={go} onDrop={onDrop} onFiles={onFiles} label={t('folders.tree')} />
        </aside>
      )}
      <div className="folders-main">
      {q.isLoading ? (
        <Spinner />
      ) : q.isError && q.error instanceof ApiError && q.error.code === 'vault_locked' ? (
        <div className="grid-scroll">
          {header}
          <div className="lock-note card">
            <Icon name="lock" size={22} />
            <div>
              <strong>{t('vault.lockedTitle')}</strong>
              <p className="muted">{t('vault.lockedHint')}</p>
              {vaults.vaultAt(path) && <button className="btn primary small" onClick={() => vaults.requestUnlock(vaults.vaultAt(path)!)}>{t('vault.unlock')}</button>}
            </div>
          </div>
        </div>
      ) : q.isError ? (
        <ErrorState error={q.error} onRetry={() => void q.refetch()} />
      ) : locked ? (
        <div className="grid-scroll">
          {header}
          <div className="lock-note card">
            <Icon name="lock" size={22} />
            <div>
              <strong>{t('rights.lockedFolder')}</strong>
              <p className="muted">{t('rights.lockedHint')}</p>
            </div>
          </div>
        </div>
      ) : (
        <MediaSections
          draggable
          sections={sections}
          header={header}
          onEndReached={() => {
            if (q.hasNextPage && !q.isFetchingNextPage) void q.fetchNextPage()
          }}
          loadMore={async (offset) => (await api.browse({ path, sort, order, type, recursive, offset, limit: PAGE })).media}
          footer={q.isFetchingNextPage ? <Spinner /> : undefined}
          empty={
            first && first.folders.length === 0 && !isRoot ? (
              <EmptyState icon="folder" title={t('folders.emptyTitle')} text={writable ? t('folders.emptyWritable') : myRights.read ? t('rights.readOnlyFolder') : t('folders.emptyText')} />
            ) : undefined
          }
        />
      )}
      </div>
      </div>
      {sharing && <ShareDialog path={sharing.path} name={sharing.name} isDir onClose={() => setSharing(null)} />}
    </div>
  )
}
