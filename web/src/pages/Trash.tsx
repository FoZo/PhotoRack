import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { api } from '../api/api'
import { errorMessage } from '../api/client'
import { EmptyState, ErrorState, PageBar, Spinner } from '../components/common'
import { Icon } from '../components/Icon'
import { useI18n } from '../i18n'
import { formatBytes } from '../lib/format'
import { useDialogs } from '../state/confirm'
import { useRefreshAll } from '../state/refresh'
import { useToast } from '../state/toast'

export function TrashPage() {
  const { t, tn, date } = useI18n()
  const toast = useToast()
  const { confirm } = useDialogs()
  const qc = useQueryClient()
  const refresh = useRefreshAll()
  const q = useQuery({ queryKey: ['trash'], queryFn: api.trash })
  const [sel, setSel] = useState<Set<string>>(new Set())
  const items = q.data?.items ?? []
  const toggle = (id: string) =>
    setSel((s) => {
      const n = new Set(s)
      if (n.has(id)) n.delete(id)
      else n.add(id)
      return n
    })

  const done = async () => {
    setSel(new Set())
    await qc.invalidateQueries({ queryKey: ['trash'] })
    await refresh()
  }
  const restore = useMutation({
    mutationFn: (ids: string[]) => api.restore(ids),
    onSuccess: async (r) => {
      toast.success(t('trash.restored', { n: r.restored }))
      await done()
    },
    onError: (e) => toast.error(errorMessage(e)),
  })
  const purge = useMutation({
    mutationFn: (ids: string[]) => api.purge(ids),
    onSuccess: async (r) => {
      toast.success(t('trash.purged', { n: r.purged }))
      await done()
    },
    onError: (e) => toast.error(errorMessage(e)),
  })

  const purgeSelected = async () => {
    if (await confirm({ title: t('trash.purgeTitle'), message: t('trash.purgeMsg', { n: sel.size }), confirmLabel: t('trash.purge'), danger: true })) purge.mutate([...sel])
  }
  const purgeAll = async () => {
    if (await confirm({ title: t('trash.emptyTitle'), message: t('trash.emptyMsg'), confirmLabel: t('trash.empty'), danger: true })) purge.mutate([])
  }

  return (
    <div className="page scroll">
      <PageBar title={t('nav.trash')} subtitle={items.length ? tn('items', items.length) : undefined}>
        {sel.size > 0 ? (
          <>
            <button className="btn small" onClick={() => restore.mutate([...sel])} disabled={restore.isPending}>
              <Icon name="rotateCcw" size={16} /> {t('trash.restoreSelected', { n: sel.size })}
            </button>
            <button className="btn small danger" onClick={() => void purgeSelected()} disabled={purge.isPending}>
              <Icon name="trash" size={16} /> {t('trash.purgeSelected', { n: sel.size })}
            </button>
            <button className="btn small" onClick={() => setSel(new Set())}>{t('common.clear')}</button>
          </>
        ) : (
          <>
            {items.length > 0 && <button className="btn small" onClick={() => setSel(new Set(items.map((i) => i.id)))}>{t('trash.selectAll')}</button>}
            {items.length > 0 && <button className="btn small danger" onClick={() => void purgeAll()} disabled={purge.isPending}>{t('trash.empty')}</button>}
          </>
        )}
      </PageBar>
      <p className="muted small-text pad-x">{t('trash.info')}</p>
      {q.isLoading ? (
        <Spinner />
      ) : q.isError ? (
        <ErrorState error={q.error} onRetry={() => void q.refetch()} />
      ) : items.length === 0 ? (
        <EmptyState icon="trash" title={t('trash.emptyTitleList')} text={t('trash.emptyText')} />
      ) : (
        <ul className="trash-grid">
          {items.map((it) => (
            <li key={it.id} className={`trash-item${sel.has(it.id) ? ' selected' : ''}`}>
              <button className="trash-thumb" onClick={() => toggle(it.id)} aria-pressed={sel.has(it.id)} aria-label={it.name}>
                {it.isDir ? <Icon name="folder" size={40} /> : it.mediaType ? <img src={`/api/v1/trash/${encodeURIComponent(it.id)}/thumb`} alt="" loading="lazy" /> : <Icon name="timeline" size={40} />}
                <span className="tile-check static" aria-hidden="true"><Icon name="check" size={14} /></span>
              </button>
              <div className="trash-meta">
                <strong title={it.name}>{it.name}</strong>
                <span className="muted small-text" title={it.originalPath}>{it.originalPath}</span>
                <span className="muted small-text">{date(it.deletedAt)}{!it.isDir && ` - ${formatBytes(it.size)}`}</span>
              </div>
              <div className="trash-actions">
                <button className="icon-btn" onClick={() => restore.mutate([it.id])} aria-label={t('common.restore')} title={t('common.restore')}><Icon name="rotateCcw" size={18} /></button>
                <button className="icon-btn danger" onClick={async () => { if (await confirm({ title: t('trash.purgeTitle'), message: t('trash.purgeMsg', { n: 1 }), confirmLabel: t('trash.purge'), danger: true })) purge.mutate([it.id]) }} aria-label={t('trash.purge')} title={t('trash.purge')}><Icon name="trash" size={18} /></button>
              </div>
            </li>
          ))}
        </ul>
      )}
    </div>
  )
}
