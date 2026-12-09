import { createContext, useCallback, useContext, useMemo, useState, type ReactNode } from 'react'
import { appUrls, type MediaUrls } from '../api/api'
import type { EditOp, Media } from '../api/types'
import { Lightbox } from '../components/Lightbox'

/** Hooks that make the viewer work on vault items (no favorites, albums, sharing, map or faces). */
export interface VaultLightbox {
  id: number
  writable: boolean
  /** Permanent delete after a strong confirmation; true when it happened. */
  remove: (m: Media) => Promise<boolean>
  /** Renames and returns the new virtual path (null when cancelled/failed). */
  rename: (m: Media, newName: string) => Promise<string | null>
  edit: (m: Media, saveMode: 'overwrite' | 'copy', ops: EditOp[]) => Promise<Media>
  /** Decrypts the item into a normal folder; returns the number of items done. */
  exportOut: (m: Media, mode: 'move' | 'copy', destination: string) => Promise<number>
  /** Called after any change so the listing refreshes. */
  changed: () => void
}

export interface LightboxOptions {
  vault?: VaultLightbox
  urls?: MediaUrls
  readOnly?: boolean
  /** Public link: whether downloading the original is allowed. */
  allowDownload?: boolean
  /**
   * Fetches the next batch for the lightbox, given the items it currently holds. Return null when
   * there is nothing more, or an empty array to be asked again (e.g. an empty timeline month).
   */
  loadMore?: (loaded: Media[]) => Promise<Media[] | null>
  /** Set when the items are shown inside an album: enables set-cover and remove-from-album. */
  album?: { id: number; canWrite: boolean }
}

interface Open {
  items: Media[]
  index: number
  opts: Required<Omit<LightboxOptions, 'loadMore' | 'album' | 'vault'>> & { vault: VaultLightbox | null; loadMore: NonNullable<LightboxOptions['loadMore']> | null; album: NonNullable<LightboxOptions['album']> | null }
}

interface Api {
  open: (items: Media[], startId: number, opts?: LightboxOptions) => void
}

const Ctx = createContext<Api | null>(null)

export function LightboxProvider({ children }: { children: ReactNode }) {
  const [state, setState] = useState<Open | null>(null)
  const open = useCallback((items: Media[], startId: number, opts: LightboxOptions = {}) => {
    const index = Math.max(0, items.findIndex((m) => m.id === startId))
    setState({
      items,
      index,
      opts: { urls: opts.urls ?? appUrls, readOnly: opts.readOnly ?? false, allowDownload: opts.allowDownload ?? true, loadMore: opts.loadMore ?? null, album: opts.album ?? null, vault: opts.vault ?? null },
    })
  }, [])
  const api = useMemo(() => ({ open }), [open])
  return (
    <Ctx.Provider value={api}>
      {children}
      {state && <Lightbox initialItems={state.items} initialIndex={state.index} opts={state.opts} onClose={() => setState(null)} />}
    </Ctx.Provider>
  )
}

export function useLightbox(): Api {
  const v = useContext(Ctx)
  if (!v) throw new Error('LightboxProvider missing')
  return v
}
