import { useQuery } from '@tanstack/react-query'
import { Link } from 'react-router-dom'
import { api, appUrls } from '../api/api'
import type { Folder, RightsObj } from '../api/types'
import { useI18n } from '../i18n'
import { folderDragItem, isVirtualPath } from '../lib/dropTargets'
import { NO_RIGHTS, rightsOf } from '../lib/rights'
import { dnd, useDragState, useDropZone, type DropHandler, type FilesHandler } from '../state/dnd'
import { selection } from '../state/selection'
import { useToast } from '../state/toast'
import { canFavoriteFolder } from '../lib/folderActions'
import { useItemActionsOptional } from '../state/itemActions'
import { useVaults } from '../state/vaults'
import { Icon } from './Icon'
import { useLongPress } from './useLongPress'

interface CardProps {
  f: Folder
  /** Caller's rights on the folder that lists this card (decides whether it can be moved). */
  parentRights: RightsObj
  selected: boolean
  selecting: boolean
  /** Marked by Ctrl+X: dimmed until pasted. */
  cut: boolean
  onDrop: DropHandler
  onFiles: FilesHandler
  /** Right-click menu. */
  onContextMenu?: (e: React.MouseEvent) => void
  /** Shows a link badge (folder linked to an album). */
  linked?: boolean
  /** Presentation only: not a drop target (lists that are not a folder listing). */
  noDrop?: boolean
  children: React.ReactNode
}

/** Folder card: link, drop target (media, folders, OS files), drag source and selectable. */
export function FolderCard({ f, parentRights, selected, selecting, cut, onDrop, onFiles, onContextMenu, linked, noDrop, children }: CardProps) {
  const actions = useItemActionsOptional()
  const { t, tn } = useI18n()
  const toast = useToast()
  const vaults = useVaults()
  // vault root: owned vaults open (after unlocking), vaults of other users stay closed for everybody else
  const ownVault = f.vault ? vaults.vaults.find((v) => v.id === f.vault!.id) : undefined
  const foreignVault = !!f.vault && !ownVault && vaults.loaded
  const vaultLocked = !!f.vault && (ownVault ? ownVault.locked : true)
  // Only something inside is accessible. It opens like any other folder and its cover is a photo
  // the caller may see, so it looks like one too; it just takes no drops.
  const traverseOnly = f.permission === 'none'
  const zone = useDropZone({ path: f.path, rights: rightsOf(f), traverseOnly: traverseOnly || vaultLocked }, onDrop, onFiles)
  const drag = useDragState()
  const item = folderDragItem(f, parentRights)
  const selectable = !!item
  const draggable = !!item && (item.canMove || item.canRead)
  const toggle = (shift: boolean) => selection.clickFolder(f, { shift, toggle: true })
  const press = useLongPress(() => {
    if (item && !selection.hasFolder(f.path)) toggle(false)
  })
  const reason = zone.over?.state === 'no' && zone.over.reason ? t(`dnd.reason.${zone.over.reason}`) : undefined
  const hint = zone.over?.state === 'ok' ? (zone.over.files ? t('folders.dropUpload') : drag?.copy ? t('folders.dropCopy') : t('folders.dropMove')) : reason
  return (
    <div
      className={`folder-card${f.vault ? ` vault${vaultLocked ? ' vault-locked' : ''}` : ''}${selected ? ' selected' : ''}${selecting ? ' selecting' : ''}${cut ? ' cut' : ''}${zone.over ? ` drop-${zone.over.state}` : ''}`}
      data-dropzone={noDrop ? undefined : f.path}
      data-path={f.path}
      draggable={draggable || undefined}
      onDragStart={
        draggable && item
          ? (e) => {
              if (press.touching) {
                e.preventDefault()
                return
              }
              dnd.start(selection.hasFolder(f.path) ? selection.dragItems() : [item], e)
            }
          : undefined
      }
      onDragEnd={draggable ? () => dnd.end() : undefined}
      onPointerDown={press.handlers.onPointerDown}
      onPointerMove={press.handlers.onPointerMove}
      onPointerUp={press.handlers.onPointerUp}
      onPointerCancel={press.handlers.onPointerCancel}
      onPointerLeave={press.handlers.onPointerLeave}
      onContextMenu={(e) => {
        press.handlers.onContextMenu(e)
        if (!e.defaultPrevented && !press.touching) onContextMenu?.(e)
      }}
      onClickCapture={press.handlers.onClickCapture}
      {...(noDrop ? {} : zone.handlers)}
    >
      <Link
        to={f.vault && ownVault ? `/vault/${ownVault.id}` : `/folders?path=${encodeURIComponent(f.path)}`}
        className="folder-link"
        aria-label={f.vault ? `${f.name} - ${foreignVault ? t('vault.foreignLocked') : vaultLocked ? t('vault.locked') : t('vault.unlocked')}` : f.name}
        title={foreignVault ? t('vault.foreignHint') : undefined}
        draggable={false}
        onClick={(e) => {
          if (f.vault) {
            if (e.shiftKey || e.ctrlKey || e.metaKey) return e.preventDefault()
            if (foreignVault) {
              e.preventDefault()
              toast.info(t('vault.foreignHint'))
            } else if (ownVault?.locked) {
              e.preventDefault()
              vaults.requestUnlock(ownVault)
            }
            return
          }
          if (!selectable) return
          if (e.shiftKey || e.ctrlKey || e.metaKey || selection.count > 0) {
            e.preventDefault()
            toggle(e.shiftKey)
          }
        }}
        onKeyDown={(e) => {
          if (e.key === ' ' && selectable) {
            e.preventDefault()
            toggle(e.shiftKey)
          }
        }}
      >
        <div className="folder-cover">
          {f.vault ? <Icon name="lock" size={36} /> : f.coverId ? <img src={appUrls.thumb({ id: f.coverId, thumbVersion: f.coverThumbVersion ?? '' }, 'sm')} alt="" loading="lazy" draggable={false} /> : <Icon name="folder" size={40} />}
        </div>
        <div className="folder-meta">
          <strong title={f.name}>{f.name}</strong>
          <span className="muted small-text">
            {f.vault
              ? foreignVault
                ? t('vault.foreignLocked')
                : vaultLocked
                  ? t('vault.locked')
                  : ownVault?.itemCount != null
                    ? `${t('vault.unlocked')} - ${tn('items', ownVault.itemCount)}`
                    : t('vault.unlocked')
              : f.itemCount === 0 && f.folderCount > 0
                ? tn('folders', f.folderCount)
                : tn('items', f.itemCount)}
            {!f.vault && f.itemCount > 0 && f.folderCount > 0 && ` - ${tn('folders', f.folderCount)}`}
          </span>
        </div>
      </Link>
      {selectable && (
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
      )}
      {f.shared && <span className="shared-dot" title={t('folders.shared')}><Icon name="users" size={14} /></span>}
      {linked && <span className="link-dot" title={t('albums.folderLinked')}><Icon name="link" size={14} /></span>}
      {actions && canFavoriteFolder(f) && !foreignVault && (
        <button
          type="button"
          className={`folder-fav${f.favorite ? ' on' : ''}`}
          aria-pressed={!!f.favorite}
          aria-label={f.favorite ? t('favorites.folderRemove') : t('favorites.folderAdd')}
          title={f.favorite ? t('favorites.folderRemove') : t('favorites.folderAdd')}
          onClick={(e) => {
            e.preventDefault()
            e.stopPropagation()
            void actions.favoriteFolders([f], !f.favorite)
          }}
        >
          <Icon name="heart" size={16} filled={!!f.favorite} />
        </button>
      )}
      {hint && <span className={`drop-hint${zone.over?.state === 'no' ? ' no' : ''}`}>{hint}</span>}
      {children}
    </div>
  )
}

interface CrumbProps {
  path: string
  name: string
  current: boolean
  onDrop: DropHandler
  onFiles: FilesHandler
}

/** Breadcrumb segment; dropping on it moves up into that ancestor. */
export function Crumb({ path, name, current, onDrop, onFiles }: CrumbProps) {
  const { t } = useI18n()
  const virtual = isVirtualPath(path)
  // same cache entry as the folder tree uses, so ancestors are usually already known
  const q = useQuery({ queryKey: ['browse', 'tree', path], queryFn: () => api.browse({ path, limit: 1 }), enabled: !virtual })
  const rights = q.data ? rightsOf(q.data) : NO_RIGHTS
  const zone = useDropZone({ path, rights, traverseOnly: q.data?.permission === 'none' }, onDrop, onFiles)
  const reason = zone.over?.state === 'no' && zone.over.reason ? t(`dnd.reason.${zone.over.reason}`) : undefined
  const cls = `crumb${current ? ' current' : ''}${zone.over ? ` drop-${zone.over.state}` : ''}`
  return current ? (
    <span className={cls} aria-current="page" data-dropzone={path} title={reason} {...zone.handlers}>
      {name}
    </span>
  ) : (
    <Link className={cls} to={path === '/' ? '/folders' : `/folders?path=${encodeURIComponent(path)}`} data-dropzone={path} title={reason} draggable={false} {...zone.handlers}>
      {name}
    </Link>
  )
}
