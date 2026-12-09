import { useQuery } from '@tanstack/react-query'
import { Link } from 'react-router-dom'
import { api, appUrls } from '../api/api'
import { useI18n } from '../i18n'
import { useLightbox } from '../state/lightbox'

export function MemoriesStrip() {
  const { t, tn } = useI18n()
  const lb = useLightbox()
  const q = useQuery({ queryKey: ['memories'], queryFn: api.memories, staleTime: 60_000 })
  const mem = q.data?.memories ?? []
  if (mem.length === 0) return null
  return (
    <section className="memories-strip" aria-label={t('nav.memories')}>
      <div className="row between">
        <h2>{t('memories.today')}</h2>
        <Link to="/memories" className="link">
          {t('memories.all')}
        </Link>
      </div>
      <div className="memory-cards">
        {mem.map((m) => (
          <button key={m.date} className="memory-card" onClick={() => lb.open(m.media, m.media[0].id)}>
            <img src={appUrls.thumb(m.media[0], 'sm')} alt="" loading="lazy" />
            <span>{tn('years_ago', m.yearsAgo)}</span>
          </button>
        ))}
      </div>
    </section>
  )
}
