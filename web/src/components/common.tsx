import type { ReactNode } from 'react'
import { Link } from 'react-router-dom'
import { errorMessage } from '../api/client'
import { useI18n } from '../i18n'
import { Icon, type IconName } from './Icon'

export function Spinner({ label }: { label?: string }) {
  const { t } = useI18n()
  return (
    <div className="center-state" role="status">
      <div className="spinner" />
      <p className="muted">{label ?? t('common.loading')}</p>
    </div>
  )
}

export function ErrorState({ error, onRetry }: { error: unknown; onRetry?: () => void }) {
  const { t } = useI18n()
  return (
    <div className="center-state" role="alert">
      <Icon name="warn" size={32} />
      <p>{error ? errorMessage(error) : t('common.error')}</p>
      {onRetry && (
        <button className="btn" onClick={onRetry}>
          {t('common.retry')}
        </button>
      )}
    </div>
  )
}

export function EmptyState({ icon, title, text, children }: { icon: IconName; title: string; text?: string; children?: ReactNode }) {
  return (
    <div className="center-state empty">
      <div className="empty-icon">
        <Icon name={icon} size={36} />
      </div>
      <h2>{title}</h2>
      {text && <p className="muted">{text}</p>}
      {children}
    </div>
  )
}

export function Segmented<T extends string>({ value, options, onChange, label }: { value: T; options: { value: T; label: string }[]; onChange: (v: T) => void; label: string }) {
  return (
    <div className="segmented" role="radiogroup" aria-label={label}>
      {options.map((o) => (
        <button key={o.value} role="radio" aria-checked={value === o.value} className={value === o.value ? 'active' : ''} onClick={() => onChange(o.value)}>
          {o.label}
        </button>
      ))}
    </div>
  )
}

/** Page header: optional back arrow, title and subtitle on the left, tools on the right. */
export function PageBar({ title, children, subtitle, back, lead }: { title: ReactNode; subtitle?: ReactNode; children?: ReactNode; back?: { to: string; label: string }; lead?: ReactNode }) {
  return (
    <div className="page-bar">
      <div className="page-head">
        {back && (
          <Link className="icon-btn page-back" to={back.to} aria-label={back.label} title={back.label}>
            <Icon name="left" />
          </Link>
        )}
        <div className="page-title">
          <h1>{title}</h1>
          {subtitle && <span className="muted">{subtitle}</span>}
        </div>
      </div>
      {/* lead: what belongs next to the title (the folder path), taking the free width */}
      {lead && <div className="page-lead">{lead}</div>}
      <div className="page-tools">{children}</div>
    </div>
  )
}
