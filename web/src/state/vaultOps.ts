import { useQueryClient } from '@tanstack/react-query'
import { useCallback } from 'react'
import { api } from '../api/api'
import { errorMessage, itemErrorText } from '../api/client'
import type { MoveResult, Vault } from '../api/types'
import { useI18n } from '../i18n'
import { startDownload } from '../lib/clipboard'
import { countEntries } from '../lib/deleteText'
import type { DragItem } from '../lib/dropTargets'
import { baseName } from '../lib/format'
import { vaultRelative, vparent } from '../lib/vault'
import { useDialogs } from './confirm'
import { selection } from './selection'
import { useToast } from './toast'

/** Actions on items inside an unlocked vault. Paths in DragItems are virtual; the API wants vault-relative ones. */
export function useVaultOps(vault: Vault) {
  const { t, tn } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const { prompt } = useDialogs()
  const id = vault.id
  const rel = useCallback((p: string) => vaultRelative(vault.path, p), [vault.path])
  const refresh = useCallback(async () => {
    await qc.invalidateQueries({ queryKey: ['vault', id] })
    await qc.invalidateQueries({ queryKey: ['vaults'] })
  }, [qc, id])

  /** Strong confirmation for permanent deletion: the user has to type a word. */
  const confirmPermanent = useCallback(
    async (entries: { isDir: boolean }[]) => {
      const { folders, files } = countEntries(entries)
      const what = folders === 0 ? tn('items', files) : files === 0 ? tn('folders', folders) : t('del.and', { a: tn('folders', folders), b: tn('items', files) })
      const word = t('vault.deleteWord')
      const v = await prompt({
        title: t('vault.deleteItemsTitle'),
        label: `${t('vault.deleteItemsMsg', { what })} ${t('vault.deleteItemsType', { word })}`,
        confirmLabel: t('common.delete'),
        validate: (x) => (x.trim().toLowerCase() === word.toLowerCase() ? null : t('vault.deleteItemsMismatch', { word })),
      })
      return v !== null
    },
    [prompt, t, tn],
  )

  const remove = useCallback(
    async (entries: DragItem[]): Promise<boolean> => {
      if (entries.length === 0 || !(await confirmPermanent(entries))) return false
      try {
        await api.vaultDeleteItems(id, entries.map((e) => rel(e.path)))
        toast.success(t('vault.deletedForever'))
        selection.clear()
        await refresh()
        return true
      } catch (e) {
        toast.error(errorMessage(e))
        return false
      }
    },
    [confirmPermanent, id, rel, refresh, toast, t],
  )

  const report = useCallback(
    (results: MoveResult['results'], names: Map<string, string>) => {
      const failed = results.filter((r) => r.error)
      if (failed.length) toast.error(tn('dnd.failed', failed.length), failed.map((r) => t('dnd.itemError', { name: names.get(r.path) ?? baseName(r.path), msg: itemErrorText(r.errorCode) })))
      return results.length - failed.length
    },
    [toast, t, tn],
  )

  /** Move or copy inside the vault; moves get an undo. */
  const transfer = useCallback(
    async (mode: 'move' | 'copy', entries: DragItem[], destRel: string): Promise<number> => {
      const items = entries.filter((e) => (mode === 'move' ? vparent(rel(e.path)) !== destRel : true))
      if (items.length === 0) {
        toast.info(t('dnd.nothingToDo'))
        return 0
      }
      const names = new Map(items.map((i) => [rel(i.path), i.name]))
      try {
        const paths = items.map((i) => rel(i.path))
        const results = (mode === 'move' ? await api.vaultMove(id, paths, destRel, 'rename') : await api.vaultCopy(id, paths, destRel, 'rename')).results
        const done = report(results, names)
        if (done > 0) {
          if (mode === 'move') {
            const back = new Map<string, string[]>()
            for (const r of results) if (!r.error && r.newPath) back.set(vparent(r.path), [...(back.get(vparent(r.path)) ?? []), r.newPath])
            toast.success(`${t('bulk.moved')}: ${tn('items', done)}`, {
              label: t('common.undo'),
              onClick: () =>
                void (async () => {
                  try {
                    for (const [folder, moved] of back) await api.vaultMove(id, moved, folder, 'rename')
                    toast.success(t('bulk.undone'))
                  } catch (e) {
                    toast.error(errorMessage(e))
                  }
                  await refresh()
                })(),
            })
          } else toast.success(`${t('bulk.copied')}: ${tn('items', done)}`)
          selection.clear()
        }
        await refresh()
        return done
      } catch (e) {
        toast.error(errorMessage(e))
        return 0
      }
    },
    [id, rel, report, refresh, toast, t, tn],
  )

  /** Decrypts items out of the vault into a normal folder. */
  const exportOut = useCallback(
    async (mode: 'move' | 'copy', entries: DragItem[], destination: string): Promise<number> => {
      try {
        const names = new Map(entries.map((i) => [rel(i.path), i.name]))
        const r = await api.vaultExport(id, entries.map((e) => rel(e.path)), destination, mode)
        const done = report(r.results, names)
        if (done > 0) {
          toast.success(`${mode === 'move' ? t('vault.movedOut') : t('vault.copiedOut')}: ${tn('items', done)}`)
          selection.clear()
        }
        await refresh()
        return done
      } catch (e) {
        toast.error(errorMessage(e))
        return 0
      }
    },
    [id, rel, report, refresh, toast, t, tn],
  )

  /** Encrypts files from normal folders into the vault (virtual source paths). */
  const importIn = useCallback(
    async (paths: string[], mode: 'move' | 'copy', intoRel?: string): Promise<number> => {
      try {
        const r = await api.vaultImport(id, paths, mode, intoRel && intoRel !== '/' ? intoRel : undefined)
        const done = report(r.results, new Map())
        if (done > 0) toast.success(`${t('vault.imported')}: ${tn('items', done)}`)
        await refresh()
        // the sources changed too
        await qc.invalidateQueries({ predicate: (q) => q.queryKey[0] !== 'me' && q.queryKey[0] !== 'formats' && q.queryKey[0] !== 'playback' })
        return done
      } catch (e) {
        toast.error(errorMessage(e))
        return 0
      }
    },
    [id, report, refresh, qc, toast, t, tn],
  )

  const download = useCallback(
    async (entries: DragItem[]) => {
      try {
        toast.info(t('folders.zipStarted'))
        startDownload((await api.vaultDownload(id, entries.map((e) => rel(e.path)))).url)
      } catch (e) {
        toast.error(errorMessage(e))
      }
    },
    [id, rel, toast, t],
  )

  return { rel, refresh, remove, transfer, exportOut, importIn, download, confirmPermanent }
}
