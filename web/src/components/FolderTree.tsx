import { useQuery } from '@tanstack/react-query'
import { useEffect, useMemo, useState } from 'react'
import { api } from '../api/api'
import type { Folder, RightsObj } from '../api/types'
import { useI18n } from '../i18n'
import { folderDragItem } from '../lib/dropTargets'
import { rightsOf } from '../lib/rights'
import { dnd, useDropZone, useHoverOpen, type DropHandler, type FilesHandler } from '../state/dnd'
import { selection } from '../state/selection'
import { Icon } from './Icon'

interface Props {
  /** '/' lists the virtual roots; any other path shows that folder as the single root node. */
  root: string
  rootName?: string
  selected: string
  onSelect: (path: string) => void
  /** Enables dropping dragged media and folders on nodes (and dragging folders out of the tree). */
  onDrop?: DropHandler
  /** Files dropped from the operating system onto a node. */
  onFiles?: FilesHandler
  label: string
}

function ancestors(path: string): string[] {
  const parts = path.split('/').filter(Boolean)
  const out: string[] = []
  for (let i = 1; i <= parts.length; i++) out.push('/' + parts.slice(0, i).join('/'))
  return out
}

/** Lazy-loaded folder tree based on /browse (works for /, and for sub-roots like /shared). */
export function FolderTree({ root, rootName, selected, onSelect, onDrop, onFiles, label }: Props) {
  const [expanded, setExpanded] = useState<Set<string>>(() => new Set(ancestors(selected)))
  // keep the ancestors of the selected folder open
  useEffect(() => {
    setExpanded((cur) => {
      const need = ancestors(selected).filter((p) => !cur.has(p))
      return need.length ? new Set([...cur, ...need]) : cur
    })
  }, [selected])
  const toggle = (p: string, on?: boolean) =>
    setExpanded((cur) => {
      const n = new Set(cur)
      if (on ?? !n.has(p)) n.add(p)
      else n.delete(p)
      return n
    })
  const rootNode = useMemo<Folder | null>(
    () => (root === '/' ? null : { path: root, name: rootName ?? root, itemCount: 0, folderCount: 1, coverId: null, coverThumbVersion: null, modifiedAt: '', permission: 'write', shared: false }),
    [root, rootName],
  )

  const onKeyDown = (e: React.KeyboardEvent<HTMLUListElement>) => {
    const target = (e.target as HTMLElement).closest<HTMLElement>('.tree-label')
    if (!target) return
    const labels = [...e.currentTarget.querySelectorAll<HTMLElement>('.tree-label')]
    const i = labels.indexOf(target)
    const path = target.dataset.path ?? ''
    const isOpen = expanded.has(path)
    const hasKids = target.dataset.kids === '1'
    if (e.key === 'ArrowDown') labels[i + 1]?.focus()
    else if (e.key === 'ArrowUp') labels[i - 1]?.focus()
    else if (e.key === 'ArrowRight') {
      if (hasKids && !isOpen) toggle(path, true)
      else labels[i + 1]?.focus()
    } else if (e.key === 'ArrowLeft') {
      if (isOpen) toggle(path, false)
      else labels.find((l) => l.dataset.path === path.slice(0, path.lastIndexOf('/')))?.focus()
    } else return
    e.preventDefault()
  }

  return (
    <ul className="tree" role="tree" aria-label={label} onKeyDown={onKeyDown}>
      {rootNode ? (
        <TreeNode folder={rootNode} depth={0} expanded={expanded} toggle={toggle} selected={selected} onSelect={onSelect} onDrop={onDrop} onFiles={onFiles} forceKids />
      ) : (
        <TreeChildren path="/" depth={0} expanded={expanded} toggle={toggle} selected={selected} onSelect={onSelect} onDrop={onDrop} onFiles={onFiles} />
      )}
    </ul>
  )
}

interface Shared {
  expanded: Set<string>
  toggle: (p: string, on?: boolean) => void
  selected: string
  onSelect: (p: string) => void
  onDrop?: DropHandler
  onFiles?: FilesHandler
  /** Caller's rights on the parent of the nodes (needed to drag them); unknown for synthetic roots. */
  parentRights?: RightsObj
}

function TreeChildren({ path, depth, ...rest }: Shared & { path: string; depth: number }) {
  const { t } = useI18n()
  const q = useQuery({ queryKey: ['browse', 'tree', path], queryFn: () => api.browse({ path, limit: 1 }) })
  if (q.isLoading) return <li className="tree-note muted small-text" style={{ paddingLeft: 12 + depth * 14 }}>{t('common.loading')}</li>
  if (q.isError) return <li className="tree-note small-text" style={{ paddingLeft: 12 + depth * 14 }}>{t('common.error')}</li>
  return (
    <>
      {(q.data?.folders ?? []).map((f) => (
        <TreeNode key={f.path} folder={f} depth={depth} {...rest} parentRights={q.data ? rightsOf(q.data) : undefined} />
      ))}
    </>
  )
}

function TreeNode({ folder, depth, expanded, toggle, selected, onSelect, onDrop, onFiles, parentRights, forceKids }: Shared & { folder: Folder; depth: number; forceKids?: boolean }) {
  const { t } = useI18n()
  const rights = rightsOf(folder)
  const locked = folder.permission === 'none'
  const open = expanded.has(folder.path)
  const kids = forceKids || folder.folderCount > 0
  const zone = useDropZone({ path: folder.path, rights, traverseOnly: locked }, onDrop, onFiles)
  // a collapsed node opens when a drag rests on it, so that deeper folders can be reached
  useHoverOpen(!!zone.over, kids && !open, () => toggle(folder.path, true))
  const dragItem = onDrop && parentRights ? folderDragItem(folder, parentRights) : null
  const draggable = !!dragItem && (dragItem.canMove || dragItem.canRead)
  const reason = zone.over?.state === 'no' && zone.over.reason ? t(`dnd.reason.${zone.over.reason}`) : undefined
  return (
    <li role="none">
      <div
        className={`tree-row${selected === folder.path ? ' selected' : ''}${zone.over ? ` drop-${zone.over.state}` : ''}`}
        style={{ paddingLeft: 4 + depth * 14 }}
        data-dropzone={onDrop ? folder.path : undefined}
        title={reason}
        draggable={draggable || undefined}
        onDragStart={
          draggable && dragItem
            ? (e) => {
                // dragging a selected folder carries the whole selection
                dnd.start(selection.hasFolder(folder.path) ? selection.dragItems() : [dragItem], e)
              }
            : undefined
        }
        onDragEnd={draggable ? () => dnd.end() : undefined}
        {...(onDrop ? zone.handlers : {})}
      >
        <button
          className="tree-toggle"
          tabIndex={-1}
          aria-label={open ? t('folders.collapse') : t('folders.expand')}
          style={{ visibility: kids ? 'visible' : 'hidden' }}
          onClick={() => toggle(folder.path)}
        >
          <Icon name={open ? 'down' : 'right'} size={14} />
        </button>
        <button
          className="tree-label"
          role="treeitem"
          aria-selected={selected === folder.path}
          aria-expanded={kids ? open : undefined}
          data-path={folder.path}
          data-kids={kids ? '1' : '0'}
          tabIndex={selected === folder.path || depth === 0 ? 0 : -1}
          title={locked ? t('folders.locked') : folder.name}
          onClick={() => onSelect(folder.path)}
        >
          <Icon name={locked ? 'lock' : 'folder'} size={15} /> <span>{folder.name}</span>
        </button>
      </div>
      {open && kids && (
        <ul role="group" className="tree-group">
          <TreeChildren path={folder.path} depth={depth + 1} expanded={expanded} toggle={toggle} selected={selected} onSelect={onSelect} onDrop={onDrop} onFiles={onFiles} />
        </ul>
      )}
    </li>
  )
}
