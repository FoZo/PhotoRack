import { useI18n } from '../i18n'
import { histogramPath, histogramTop, type Histogram as Data } from '../lib/histogram'

/** From this share of the pixels on, a mark says that the picture is blown out or blocked up. */
const MARK = 0.001

export function Histogram({ data }: { data: Data | null }) {
  const { t } = useI18n()
  const top = data ? histogramTop(data) : 1
  const pct = (v: number) => (v * 100).toFixed(v < 0.1 ? 1 : 0)
  const mark = (side: 'shadows' | 'highlights', share: number) => {
    if (share < MARK) return null
    const text = t(side === 'shadows' ? 'develop.blocked' : 'develop.blown', { n: pct(share) })
    return <span className={`histogram-mark ${side}`} role="img" aria-label={text} title={text} />
  }
  return (
    <div className="histogram">
      <svg viewBox="0 0 255 100" preserveAspectRatio="none" role="img" aria-label={t('develop.histogram')}>
        {data && (['r', 'g', 'b'] as const).map((c) => <path key={c} className={c} d={histogramPath(data[c], top)} />)}
      </svg>
      {data && mark('shadows', data.blocked)}
      {data && mark('highlights', data.blown)}
    </div>
  )
}
