import type { QueryClient } from '@tanstack/react-query'
import type { Vault } from '../api/types'

/**
 * What the vault provider offers to parts of the page outside of it (the photo viewer): asking for the
 * password of a vault, and locking one again that locks on leaving. Empty on pages without vaults.
 */
interface VaultAccess {
  requestUnlock?: (v: Vault, onUnlocked: (v: Vault) => void) => void
  lockIfLeft?: (v: Vault) => void
}

export const vaultAccess: VaultAccess = {}

/** The own vault that `path` lies in, from the list loaded before. */
export const vaultOfPath = (qc: QueryClient, path: string): Vault | undefined =>
  qc.getQueryData<Vault[]>(['vaults'])?.find((v) => path === v.path || path.startsWith(`${v.path}/`))
