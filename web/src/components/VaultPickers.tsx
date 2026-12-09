import { useI18n } from '../i18n'
import type { Vault } from '../api/types'
import type { DragItem } from '../lib/dropTargets'
import { useVaultOps } from '../state/vaultOps'
import { FolderPicker } from './FolderPicker'
import { VaultFolderPicker } from './VaultPicker'

export interface VaultPick {
  kind: 'move' | 'copy' | 'exportMove' | 'exportCopy'
  entries: DragItem[]
}

/** Destination pickers for the four vault transfers: move/copy inside, move/copy out to a normal folder. */
export function VaultPickers({ vault, pick, onClose }: { vault: Vault; pick: VaultPick | null; onClose: () => void }) {
  const { t } = useI18n()
  const ops = useVaultOps(vault)
  if (!pick) return null
  if (pick.kind === 'move' || pick.kind === 'copy') {
    return (
      <VaultFolderPicker
        vault={vault}
        title={pick.kind === 'move' ? t('bulk.moveTo') : t('bulk.copyTo')}
        confirmLabel={pick.kind === 'move' ? t('common.move') : t('common.copy')}
        exclude={pick.entries.filter((e) => e.isDir).map((e) => e.path)}
        onClose={onClose}
        onPick={(dest) => {
          onClose()
          void ops.transfer(pick.kind as 'move' | 'copy', pick.entries, dest)
        }}
      />
    )
  }
  const move = pick.kind === 'exportMove'
  return (
    <FolderPicker
      title={move ? t('vault.moveOut') : t('vault.copyOut')}
      confirmLabel={move ? t('vault.moveOutShort') : t('vault.copyOutShort')}
      onClose={onClose}
      onPick={(dest) => {
        onClose()
        void ops.exportOut(move ? 'move' : 'copy', pick.entries, dest)
      }}
    />
  )
}
