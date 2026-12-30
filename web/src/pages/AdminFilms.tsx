import { useQuery, useQueryClient } from '@tanstack/react-query'
import { useRef, useState } from 'react'
import { api } from '../api/api'
import { errorMessage } from '../api/client'
import type { FilmLook } from '../api/types'
import { ErrorState, Spinner } from '../components/common'
import { Icon } from '../components/Icon'
import { useI18n } from '../i18n'
import { useDialogs } from '../state/confirm'

/** Film looks (LUT files) added to the recipes of the RAW editor for all users of the server. */
export function FilmsTab() {
  const { t } = useI18n()
  const { confirm } = useDialogs()
  const qc = useQueryClient()
  const films = useQuery({ queryKey: ['films'], queryFn: api.films })
  const files = useRef<HTMLInputElement>(null)
  const [adding, setAdding] = useState(false)
  const [error, setError] = useState<string | null>(null)

  const add = async (list: File[]) => {
    // Packages often hold each look twice; the version for Display P3 would give wrong colors here.
    const usable = list.filter((f) => !/display[ _-]*p3/i.test(f.name))
    setAdding(true)
    const failed: string[] = []
    let reason = ''
    for (const f of usable) {
      try {
        await api.filmAdd(f)
      } catch (e) {
        failed.push(f.name)
        reason = errorMessage(e)
      }
    }
    setAdding(false)
    setError(failed.length ? `${reason} (${failed.join(', ')})` : usable.length ? null : t('err.bad_lut'))
    await qc.invalidateQueries({ queryKey: ['films'] })
  }
  const remove = async (f: FilmLook) => {
    if (!(await confirm({ title: t('common.delete'), message: t('develop.filmDelete', { name: f.name }), confirmLabel: t('common.delete'), danger: true }))) return
    try {
      await api.filmDelete(f.id)
      setError(null)
    } catch (e) {
      setError(errorMessage(e))
    }
    await qc.invalidateQueries({ queryKey: ['films'] })
  }

  if (films.isLoading) return <Spinner />
  if (films.isError) return <ErrorState error={films.error} onRetry={() => void films.refetch()} />
  const own = (films.data ?? []).filter((f) => f.group === 'own')
  return (
    <section className="card stack">
      <h2>{t('develop.filmsAdded')}</h2>
      <p>{t('admin.filmsIntro')}</p>
      <p className="muted small-text">{t('develop.filmAddHint')}</p>
      <div>
        <button className="btn primary" onClick={() => files.current?.click()} disabled={adding}>{t('develop.filmAdd')}</button>
        <input
          ref={files}
          type="file"
          accept=".cube,.png"
          multiple
          hidden
          onChange={(e) => {
            const list = [...(e.target.files ?? [])]
            e.target.value = ''
            if (list.length) void add(list)
          }}
        />
      </div>
      {adding && <Spinner />}
      {error && <p className="form-error" role="alert">{error}</p>}
      {own.length > 0 && (
        <ul className="list">
          {own.map((f) => (
            <li key={f.id}>
              <Icon name="image" size={20} />
              <strong className="grow">{f.name}</strong>
              <button className="btn small danger" onClick={() => void remove(f)} aria-label={`${t('common.delete')}: ${f.name}`}>{t('common.delete')}</button>
            </li>
          ))}
        </ul>
      )}
    </section>
  )
}
