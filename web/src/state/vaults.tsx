import { useQuery, useQueryClient } from '@tanstack/react-query'
import { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState, type ReactNode } from 'react'
import { useLocation, useNavigate } from 'react-router-dom'
import { api } from '../api/api'
import { API, setVaultHooks } from '../api/client'
import type { Vault } from '../api/types'
import { CreateVaultDialog, UnlockDialog, VaultSettingsDialog } from '../components/VaultDialogs'
import { useToast } from './toast'
import { useI18n } from '../i18n'
import { parentPath } from '../lib/format'
import { leftVaults } from '../lib/vault'
import { vaultAccess } from './vaultAccess'
import { purgeVaultQueries, vaultSession } from './vaultSession'

export const VAULTS_KEY = ['vaults']

interface UnlockOpts {
  /** Stay on the current page after unlocking (auto-lock recovery) instead of opening the vault. */
  stay?: boolean
  onUnlocked?: (v: Vault) => void
}

interface Api {
  vaults: Vault[]
  loaded: boolean
  vaultAt: (path: string) => Vault | undefined
  requestUnlock: (v: Vault, o?: UnlockOpts) => void
  refresh: () => Promise<void>
  /** Locks a vault now and forgets all of its cached content. */
  lock: (id: number) => Promise<void>
  /** Opens the vault if unlocked, otherwise asks for the password first. */
  open: (v: Vault) => void
  /** Guided "lock this folder" flow. */
  createFor: (path: string, name: string) => void
  settingsFor: (id: number) => void
}

const Ctx = createContext<Api | null>(null)

/** Owns the vault list, the auto-lock bookkeeping and the unlock dialog. Mounted inside the authenticated shell. */
export function VaultProvider({ children }: { children: ReactNode }) {
  const qc = useQueryClient()
  const navigate = useNavigate()
  const [dialog, setDialog] = useState<{ vault: Vault; opts: UnlockOpts } | null>(null)
  const toast = useToast()
  const { t } = useI18n()
  const [creating, setCreating] = useState<{ path: string; name: string } | null>(null)
  const [settingsId, setSettingsId] = useState<number | null>(null)
  const dialogRef = useRef(dialog)
  dialogRef.current = dialog
  const q = useQuery({
    queryKey: VAULTS_KEY,
    queryFn: api.vaults,
    staleTime: 10_000,
    refetchInterval: (query) => {
      const d = query.state.data
      if (d?.some((v) => v.job && !v.job.error)) return 1500
      return d?.some((v) => !v.locked) ? 30_000 : false
    },
  })
  const vaults = useMemo(() => q.data ?? [], [q.data])
  const settingsVault = vaults.find((v) => v.id === settingsId) ?? null
  const vaultsRef = useRef(vaults)
  vaultsRef.current = vaults

  // detect vaults that locked on the server (auto-lock, other session): drop their cached content
  const prev = useRef<Map<number, boolean>>(new Map())
  useEffect(() => {
    if (!q.data) return
    for (const v of q.data) {
      if (v.locked && prev.current.get(v.id) === false) {
        vaultSession.markLocked(v.id)
        purgeVaultQueries(qc, v.id)
      }
      if (!v.locked && !vaultSession.unlockedAt(v.id)) vaultSession.touch(v.id)
      if (v.locked) vaultSession.markLocked(v.id)
    }
    // vaults that vanished (decrypted back to a normal folder, deleted elsewhere)
    const now = new Set(q.data.map((v) => v.id))
    for (const [id] of prev.current) {
      if (now.has(id)) continue
      vaultSession.markLocked(id)
      purgeVaultQueries(qc, id)
      void qc.invalidateQueries({ predicate: (x) => x.queryKey[0] !== 'me' && x.queryKey[0] !== 'formats' })
      if (window.location.pathname.startsWith(`/vault/${id}`)) navigate('/folders')
    }
    prev.current = new Map(q.data.map((v) => [v.id, v.locked]))
  }, [q.data, qc, navigate])

  const requestUnlock = useCallback((v: Vault, o: UnlockOpts = {}) => {
    if (dialogRef.current?.vault.id === v.id) return
    setDialog({ vault: v, opts: o })
  }, [])

  useEffect(() => {
    setVaultHooks({
      onActivity: (id) => vaultSession.touch(id),
      onLocked: (id) => {
        if (id === null) {
          // unknown vault (e.g. an upload failed with 423): find out which one locked
          const before = vaultsRef.current.filter((v) => !v.locked).map((v) => v.id)
          void qc.refetchQueries({ queryKey: VAULTS_KEY }).then(() => {
            const now = qc.getQueryData<Vault[]>(VAULTS_KEY) ?? []
            const v = now.find((x) => x.locked && before.includes(x.id))
            if (v) requestUnlock(v, { stay: true })
          })
          return
        }
        vaultSession.markLocked(id)
        purgeVaultQueries(qc, id)
        let target: Vault | undefined
        qc.setQueryData<Vault[]>(VAULTS_KEY, (old) =>
          old?.map((v) => {
            if (v.id !== id) return v
            target = { ...v, locked: true, itemCount: null }
            return target
          }),
        )
        target ??= vaultsRef.current.find((v) => v.id === id)
        if (target) requestUnlock(target, { stay: true })
        void qc.invalidateQueries({ queryKey: VAULTS_KEY })
      },
    })
    return () => setVaultHooks({ onActivity: () => {}, onLocked: () => {} })
  }, [qc, requestUnlock])

  const refresh = useCallback(async () => {
    await qc.invalidateQueries({ queryKey: VAULTS_KEY })
  }, [qc])

  const lock = useCallback(
    async (id: number) => {
      try {
        await api.vaultLock(id)
      } finally {
        vaultSession.markLocked(id)
        purgeVaultQueries(qc, id)
        await qc.invalidateQueries({ queryKey: VAULTS_KEY })
      }
    },
    [qc],
  )
  const lockRef = useRef(lock)
  lockRef.current = lock

  useEffect(() => {
    vaultAccess.requestUnlock = (v, onUnlocked) => requestUnlock(v, { stay: true, onUnlocked })
    vaultAccess.lockIfLeft = (v) => {
      const at = window.location.pathname
      if (v.autoLockMinutes === 0 && at !== `/vault/${v.id}` && !at.startsWith(`/vault/${v.id}/`)) void lockRef.current(v.id)
    }
    return () => {
      vaultAccess.requestUnlock = undefined
      vaultAccess.lockIfLeft = undefined
    }
  }, [requestUnlock])

  // Vaults set to lock on leaving (autoLockMinutes 0): lock them when the page leaves the vault,
  // and when the tab is closed or reloaded, so every opening asks again.
  const { pathname } = useLocation()
  const prevPath = useRef(pathname)
  useEffect(() => {
    const from = prevPath.current
    prevPath.current = pathname
    for (const v of leftVaults(vaultsRef.current, from, pathname)) void lockRef.current(v.id)
  }, [pathname])
  useEffect(() => {
    const onHide = () => {
      for (const v of vaultsRef.current) {
        if (v.locked || v.autoLockMinutes !== 0) continue
        vaultSession.markLocked(v.id)
        void fetch(`${API}/vaults/${v.id}/lock`, { method: 'POST', keepalive: true, credentials: 'same-origin', headers: { 'X-PhotoRack-Request': '1' } }).catch(() => {})
      }
    }
    window.addEventListener('pagehide', onHide)
    return () => window.removeEventListener('pagehide', onHide)
  }, [])

  const open = useCallback(
    (v: Vault) => {
      if (v.locked) requestUnlock(v)
      else navigate(`/vault/${v.id}`)
    },
    [navigate, requestUnlock],
  )

  const value = useMemo<Api>(
    () => ({
      vaults,
      loaded: q.isSuccess,
      vaultAt: (p) => vaults.find((v) => p === v.path || p.startsWith(`${v.path}/`)),
      requestUnlock,
      refresh,
      lock,
      open,
      createFor: (path, name) => setCreating({ path, name }),
      settingsFor: setSettingsId,
    }),
    [vaults, q.isSuccess, requestUnlock, refresh, lock, open],
  )

  return (
    <Ctx.Provider value={value}>
      {children}
      {creating && (
        <CreateVaultDialog
          folderPath={creating.path}
          folderName={creating.name}
          vaults={vaults}
          onClose={() => {
            setCreating(null)
            void qc.invalidateQueries({ predicate: (x) => x.queryKey[0] !== 'me' && x.queryKey[0] !== 'formats' })
          }}
          onCreated={(v) => {
            vaultSession.markUnlocked(v.id)
            qc.setQueryData<Vault[]>(VAULTS_KEY, (old) => [...(old ?? []).filter((x) => x.id !== v.id), v])
          }}
        />
      )}
      {settingsVault && (
        <VaultSettingsDialog
          vault={settingsVault}
          onClose={() => setSettingsId(null)}
          onChanged={() => void qc.invalidateQueries({ queryKey: VAULTS_KEY })}
          onGone={(what) => {
            const v = settingsVault
            setSettingsId(null)
            vaultSession.markLocked(v.id)
            purgeVaultQueries(qc, v.id)
            toast.success(what === 'deleted' ? t('vault.deleted') : t('vault.decryptStarted'))
            void qc.invalidateQueries({ predicate: (x) => x.queryKey[0] !== 'me' && x.queryKey[0] !== 'formats' })
            if (window.location.pathname.startsWith(`/vault/${v.id}`)) navigate(`/folders?path=${encodeURIComponent(parentPath(v.path))}`)
          }}
        />
      )}
      {dialog && (
        <UnlockDialog
          vault={dialog.vault}
          onClose={() => setDialog(null)}
          onUnlocked={(v) => {
            setDialog(null)
            vaultSession.markUnlocked(v.id)
            qc.setQueryData<Vault[]>(VAULTS_KEY, (old) => old?.map((x) => (x.id === v.id ? v : x)))
            void qc.invalidateQueries({ queryKey: ['vault', v.id] })
            void qc.invalidateQueries({ queryKey: VAULTS_KEY })
            dialog.opts.onUnlocked?.(v)
            if (!dialog.opts.stay) navigate(`/vault/${v.id}`)
          }}
        />
      )}
    </Ctx.Provider>
  )
}

export function useVaults(): Api {
  const v = useContext(Ctx)
  if (!v) throw new Error('VaultProvider missing')
  return v
}

/** Like useVaults but returns null outside the provider (e.g. on public link pages). */
export function useVaultsOptional(): Api | null {
  return useContext(Ctx)
}
