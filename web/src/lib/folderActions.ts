import type { Folder } from '../api/types'
import { isRealFolder } from './dropTargets'
import { rightsOf } from './rights'

/** A folder being added to an album. */
export interface AlbumFolderSource {
  path: string
  name: string
  hasSubfolders: boolean
}

/** Folders that can be favorites: real folders the caller can read (a vault root only for its owner). */
export function canFavoriteFolder(f: Folder): boolean {
  return isRealFolder(f.path) && f.permission !== 'none' && rightsOf(f).read && (!f.vault || f.vault.id !== undefined)
}

/** Folders whose media may be added to an album: no vaults. */
export function canAlbumFolder(f: Folder): boolean {
  return !f.vault && isRealFolder(f.path) && f.permission !== 'none' && rightsOf(f).read
}

export function toAlbumSource(f: Folder): AlbumFolderSource {
  return { path: f.path, name: f.name, hasSubfolders: f.folderCount > 0 }
}
