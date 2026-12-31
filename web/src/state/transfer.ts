import { useQueryClient } from '@tanstack/react-query'
import { useCallback } from 'react'
import { api } from '../api/api'
import { errorMessage, itemErrorText } from '../api/client'
import type { ConflictPolicy, MoveResult, RightsObj } from '../api/types'
import { useI18n } from '../i18n'
import { planItems, type DragItem } from '../lib/dropTargets'
import { baseName, parentPath } from '../lib/format'
import { rightsOf } from '../lib/rights'
import { useDialogs } from './confirm'
import { useRefreshAll } from './refresh'
import { useToast } from './toast'
import { vaultAccess, vaultOfPath } from './vaultAccess'

type ItemResult = MoveResult['results'][number]

/**
 * Groups successful move results by the folder the item (file or folder) came from, for undoing a move.
 * Items that did not actually change place (newPath equals path) are left out.
 */
export function undoPlan(results: { path: string; newPath?: string; error?: string }[]): Map<string, string[]> {
  const plan = new Map<string, string[]>()
  for (const r of results) {
    if (r.error || !r.newPath || r.newPath === r.path) continue
    const from = parentPath(r.path)
    const list = plan.get(from) ?? []
    list.push(r.newPath)
    plan.set(from, list)
  }
  return plan
}

/** Results of a "skip" first pass that stopped on a name collision. */
export function conflictsOf(results: ItemResult[]): ItemResult[] {
  return results.filter((r) => r.errorCode === 'conflict')
}

/** Replaces the conflicting entries of the first pass with the results of the second pass. */
export function mergeResults(first: ItemResult[], second: ItemResult[]): ItemResult[] {
  const byPath = new Map(second.map((r) => [r.path, r]))
  return first.map((r) => (r.errorCode === 'conflict' ? byPath.get(r.path) ?? r : r))
}

export interface TransferOptions {
  /** Rights on the destination, when the caller already knows them (decides if overwriting is offered). */
  destRights?: RightsObj
}

/**
 * Moves or copies items (media and folders) and reports the outcome. The first pass uses the "skip"
 * policy; if names collide the user is asked once and the choice is applied to the colliding items.
 * Files for a place inside an unlocked vault are encrypted into it. Moves get an "Undo" toast that moves everything back to the original parents. Returns the number
 * of items that were transferred.
 */
export function useTransfer() {
  const { t, tn } = useI18n()
  const toast = useToast()
  const refresh = useRefreshAll()
  const { conflict } = useDialogs()
  const qc = useQueryClient()
  return useCallback(
    async (mode: 'move' | 'copy', items: DragItem[], dest: string, opts: TransferOptions = {}): Promise<number> => {
      const plan = planItems(items, dest, mode === 'copy')
      if (!plan.ok) {
        toast.info(t('dnd.nothingToDo'))
        return 0
      }
      const send = (paths: string[], policy: ConflictPolicy) => (mode === 'move' ? api.move(paths, dest, policy) : api.copy(paths, dest, policy))
      const names = new Map(plan.items.map((i) => [i.path, i.name]))
      const reportFailed = (failed: ItemResult[]) => {
        if (failed.length === 0) return
        toast.error(
          tn('dnd.failed', failed.length),
          failed.map((r) => t('dnd.itemError', { name: names.get(r.path) ?? baseName(r.path), msg: itemErrorText(r.errorCode) })),
        )
      }
      const vault = vaultOfPath(qc, dest)
      if (vault) {
        try {
          const { results } = await api.vaultImport(vault.id, plan.items.map((i) => i.path), mode, dest === vault.path ? undefined : dest.slice(vault.path.length))
          const failed = results.filter((r) => r.error)
          reportFailed(failed)
          const done = results.length - failed.length
          if (done > 0) toast.success(`${t('vault.imported')}: ${tn('items', done)}`)
          await refresh()
          return done
        } catch (e) {
          toast.error(errorMessage(e))
          return 0
        } finally {
          vaultAccess.lockIfLeft?.(vault)
          void qc.invalidateQueries({ queryKey: ['vaults'] })
        }
      }
      try {
        let results = (await send(plan.items.map((i) => i.path), 'skip')).results
        let skipped = 0
        const clashes = conflictsOf(results)
        if (clashes.length > 0) {
          let destRights = opts.destRights
          if (!destRights) {
            try {
              destRights = rightsOf(await api.browse({ path: dest, limit: 1 }))
            } catch {
              destRights = undefined
            }
          }
          const choice = await conflict({
            mode,
            names: clashes.map((c) => names.get(c.path) ?? baseName(c.path)),
            destination: dest,
            canOverwrite: !!destRights?.edit,
          })
          if (choice === null || choice === 'skip') skipped = clashes.length
          else results = mergeResults(results, (await send(clashes.map((c) => c.path), choice)).results)
          if (skipped) results = results.filter((r) => r.errorCode !== 'conflict')
        }
        const failed = results.filter((r) => r.error)
        const done = results.length - failed.length
        reportFailed(failed)
        if (done > 0) {
          const extra = skipped ? ` (${tn('dnd.skipped', skipped)})` : ''
          if (mode === 'move') {
            const undo = undoPlan(results)
            toast.success(`${t('bulk.moved')}: ${tn('items', done)}${extra}`, {
              label: t('common.undo'),
              onClick: () => {
                void (async () => {
                  try {
                    let bad = 0
                    for (const [folder, moved] of undo) bad += (await api.move(moved, folder, 'rename')).results.filter((r) => r.error).length
                    if (bad) toast.error(tn('dnd.failed', bad))
                    else toast.success(t('bulk.undone'))
                  } catch (e) {
                    toast.error(errorMessage(e))
                  }
                  await refresh()
                })()
              },
            })
          } else toast.success(`${t('bulk.copied')}: ${tn('items', done)}${extra}`)
        } else if (skipped && !failed.length) toast.info(tn('dnd.skipped', skipped))
        await refresh()
        return done
      } catch (e) {
        toast.error(errorMessage(e))
        return 0
      }
    },
    [t, tn, toast, refresh, conflict, qc],
  )
}
