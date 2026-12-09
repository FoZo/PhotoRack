import { useEffect, useRef, useState } from 'react'
import { useI18n } from '../i18n'
import { useVaultOps } from '../state/vaultOps'
import type { Vault } from '../api/types'
import { useSelection } from '../state/selection'
import { Icon } from './Icon'
import { VaultPickers } from './VaultPickers'

/** Selection actions while a vault is open: everything goes through the vault API. */
export function VaultSelectionBar({ vault }: { vault: Vault }) {
  const { t, tn } = useI18n()
  const sel = useSelection()
  const ops = useVaultOps(vault)
  const [picker, setPicker] = useState<'move' | 'copy' | 'exportMove' | 'exportCopy' | null>(null)
  const [busy, setBusy] = useState(false)
  const entries = sel.api.dragItems()
  const writable = sel.vault?.writable ?? false
  const guard = async (fn: () => Promise<unknown>) => {
    setBusy(true)
    try {
      await fn()
    } finally {
      setBusy(false)
    }
  }
  const delRef = useRef<() => void>(() => undefined)
  delRef.current = () => {
    if (writable) void guard(() => ops.remove(entries))
  }
  useEffect(() => {
    const h = (e: KeyboardEvent) => {
      if (e.key !== 'Delete' || e.ctrlKey || e.metaKey || e.altKey || e.defaultPrevented) return
      const el = e.target as HTMLElement | null
      if (el?.tagName === 'INPUT' || el?.tagName === 'TEXTAREA' || el?.tagName === 'SELECT' || el?.isContentEditable) return
      if (document.querySelector('.lightbox, dialog[open]')) return
      e.preventDefault()
      delRef.current()
    }
    window.addEventListener('keydown', h)
    return () => window.removeEventListener('keydown', h)
  }, [])
  const btn = (label: string, icon: Parameters<typeof Icon>[0]['name'], onClick: () => void, danger = false) => (
    <button className={`icon-btn${danger ? ' danger' : ''}`} disabled={busy} onClick={onClick} aria-label={label} title={label}>
      <Icon name={icon} />
    </button>
  )
  return (
    <div className="selection-bar vault-sel" role="toolbar" aria-label={t('bulk.title')}>
      <button className="icon-btn" onClick={() => sel.api.clear()} aria-label={t('bulk.clear')} title={t('bulk.clear')}>
        <Icon name="close" />
      </button>
      <strong className="sel-count">{tn('selected', sel.count)}</strong>
      <button className="btn small ghost sel-all" onClick={() => sel.api.selectAllLoaded()}>{t('bulk.selectAll')}</button>
      <span className="grow" />
      {btn(t('common.download'), 'download', () => void guard(() => ops.download(entries)))}
      {writable && btn(t('folders.moveTo'), 'move', () => setPicker('move'))}
      {writable && btn(t('folders.copyTo'), 'copy', () => setPicker('copy'))}
      {writable && btn(t('vault.moveOut'), 'external', () => setPicker('exportMove'))}
      {writable && btn(t('vault.copyOut'), 'upload', () => setPicker('exportCopy'))}
      {writable && btn(t('vault.deleteForever'), 'trash', () => void guard(() => ops.remove(entries)), true)}
      <VaultPickers vault={vault} pick={picker ? { kind: picker, entries } : null} onClose={() => setPicker(null)} />
    </div>
  )
}
