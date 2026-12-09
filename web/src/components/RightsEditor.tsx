import { useState } from 'react'
import { useI18n, type TKey } from '../i18n'
import { PRESET_KEYS, RIGHTS, presetOf, presetRights, toggleRight, type PresetKey } from '../lib/rights'
import type { Right } from '../api/types'

interface Props {
  value: Right[]
  onChange: (v: Right[]) => void
  /** false for shares of personal folders: the share right is never grantable there. */
  allowShare?: boolean
  /** Offer the "No access" preset (admin rules only). */
  allowNone?: boolean
  disabled?: boolean
  label?: string
  /** Always show the individual checkboxes instead of only for custom sets. */
  expanded?: boolean
}

/** Preset dropdown plus the six individual right checkboxes. */
export function RightsEditor({ value, onChange, allowShare = true, allowNone = false, disabled, label, expanded }: Props) {
  const { t } = useI18n()
  const preset = presetOf(value, allowShare)
  const [open, setOpen] = useState(false)
  const presets = PRESET_KEYS.filter((k) => allowNone || k !== 'none')
  const rights = RIGHTS.filter((r) => allowShare || r !== 'share')
  const showBoxes = expanded || open || preset === 'custom'
  return (
    <div className="rights-editor">
      <select
        aria-label={label ?? t('rights.preset')}
        value={preset}
        disabled={disabled}
        onChange={(e) => {
          const v = e.target.value
          if (v === 'custom') {
            setOpen(true)
            if (!value.length) onChange(['read'])
          } else {
            setOpen(false)
            onChange(presetRights(v as PresetKey, allowShare))
          }
        }}
      >
        {presets.map((k) => (
          <option key={k} value={k}>{t(`preset.${k}` as TKey)}</option>
        ))}
        {preset === 'custom' && <option value="custom">{t('preset.custom')}</option>}
        {preset !== 'custom' && <option value="custom">{t('preset.custom')}...</option>}
      </select>
      {showBoxes && (
        <div className="rights-boxes" role="group" aria-label={t('rights.custom')}>
          {rights.map((r) => (
            <label key={r} className="check small-text" title={t(`right.${r}.hint` as TKey)}>
              <input
                type="checkbox"
                checked={value.includes(r)}
                disabled={disabled || (r === 'read' && value.length > 1)}
                onChange={(e) => onChange(toggleRight(value, r, e.target.checked))}
              />
              {t(`right.${r}` as TKey)}
            </label>
          ))}
        </div>
      )}
    </div>
  )
}

/** Compact read-only summary of a rights set (preset name or the list of rights). */
export function rightsLabel(t: (k: TKey) => string, list: Right[], allowShare = true): string {
  const p = presetOf(list, allowShare)
  if (p !== 'custom') return t(`preset.${p}` as TKey)
  return list.map((r) => t(`right.${r}` as TKey)).join(', ')
}
