import { useQueryClient, type UseQueryResult } from '@tanstack/react-query'
import { lazy, Suspense, useState } from 'react'
import { api } from '../api/api'
import { errorMessage } from '../api/client'
import type { Face, Media, MediaDetail } from '../api/types'
import { Link } from 'react-router-dom'
import { useI18n } from '../i18n'
import { formatBytes, formatDuration, toLocalInput } from '../lib/format'
import { actionsFor, rightsOf } from '../lib/rights'
import { useFeatures } from '../state/features'
import { useToast } from '../state/toast'
import { Icon } from './Icon'

const MiniMap = lazy(() => import('./MiniMap').then((m) => ({ default: m.MiniMap })))

interface Props {
  media: Media
  detail: UseQueryResult<MediaDetail>
  readOnly: boolean
  showFaces: boolean
  onToggleFaces: () => void
  onPickFace: (f: Face) => void
  onHoverFace: (id: number | null) => void
  onUpdated: (m: Media) => void
  onClose: () => void
  onShowOnMap: (lat: number, lon: number) => void
  /** Vault items: no map (location would be a plaintext leak into tiles requests). */
  hideMap?: boolean
}

export function InfoPanel({ media, detail, readOnly, showFaces, onToggleFaces, onPickFace, onHoverFace, onUpdated, onClose, onShowOnMap, hideMap }: Props) {
  const { t, dateTime } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const [editing, setEditing] = useState(false)
  const [val, setVal] = useState('')
  const features = useFeatures()
  const exif = detail.data?.exif
  const lat = exif?.latitude
  const lon = exif?.longitude
  const place = detail.data?.place
  const placeText = place ? [place.city, place.region && place.region !== place.city ? place.region : null, place.country].filter(Boolean).join(', ') : ''
  const faces = detail.data?.faces ?? []
  const albums = detail.data?.albums ?? []

  const rows: [string, string | null | undefined][] = [
    [t('info.name'), media.name],
    [t('info.location'), detail.data?.folderPath ?? media.path?.replace(/\/[^/]*$/, '') ?? null],
    [t('info.taken'), media.takenAt ? dateTime(media.takenAt) : null],
    [t('info.size'), formatBytes(media.size)],
    [t('info.dimensions'), media.width && media.height ? `${media.width} x ${media.height}` : null],
    [t('info.duration'), media.type === 'video' ? formatDuration(media.durationMs) : null],
    [t('info.type'), `${media.mime} (${media.ext.toUpperCase()})`],
    [t('info.camera'), [exif?.make, exif?.model].filter(Boolean).join(' ') || null],
    [t('info.lens'), exif?.lens],
    [t('info.iso'), exif?.iso ? String(exif.iso) : null],
    [t('info.exposure'), exif?.exposureTime ? `${exif.exposureTime} s` : null],
    [t('info.aperture'), exif?.fNumber ? `f/${exif.fNumber}` : null],
    [t('info.focal'), exif?.focalLength ? `${exif.focalLength} mm` : null],
    [t('info.codec'), exif?.videoCodec],
  ]

  const saveDate = async () => {
    const d = new Date(val)
    if (isNaN(d.getTime())) return
    try {
      const m = await api.patchMedia(media.id, d.toISOString())
      onUpdated(m)
      setEditing(false)
      toast.success(t('common.saved'))
      void qc.invalidateQueries({ predicate: (q) => q.queryKey[0] !== 'me' && q.queryKey[0] !== 'formats' })
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }

  return (
    <aside className="info-panel" aria-label={t('lb.info')}>
      <button className="icon-btn info-close" onClick={onClose} aria-label={t('common.close')} title={t('common.close')}>
        <Icon name="close" />
      </button>
      <h3>{t('lb.info')}</h3>
      <dl>
        {rows
          .filter(([, v]) => v)
          .map(([k, v]) => (
            <div key={k} className="info-row">
              <dt>{k}</dt>
              <dd>{v}</dd>
            </div>
          ))}
      </dl>
      {!readOnly && actionsFor(rightsOf(media)).changeDate && (
        <div className="info-edit">
          {editing ? (
            <form
              className="stack"
              onSubmit={(e) => {
                e.preventDefault()
                void saveDate()
              }}
            >
              <label className="field">
                <span>{t('info.taken')}</span>
                <input type="datetime-local" value={val} onChange={(e) => setVal(e.target.value)} required />
              </label>
              <div className="row">
                <button type="submit" className="btn primary small">
                  {t('common.save')}
                </button>
                <button type="button" className="btn small" onClick={() => setEditing(false)}>
                  {t('common.cancel')}
                </button>
              </div>
            </form>
          ) : (
            <button
              className="btn small"
              onClick={() => {
                setVal(toLocalInput(media.takenAt))
                setEditing(true)
              }}
            >
              <Icon name="calendar" size={16} /> {t('info.editDate')}
            </button>
          )}
        </div>
      )}
      {albums.length > 0 && (
        <div className="info-albums">
          <h4>{t('albums.inAlbums')}</h4>
          <div className="row wrap">
            {albums.map((a) => (
              <Link key={a.id} className="chip" to={`/albums/${a.id}`} onClick={onClose}>{a.name}</Link>
            ))}
          </div>
        </div>
      )}
      {features.faces && !readOnly && faces.length > 0 && (
        <div className="info-faces">
          <h4>{t('people.faces')}</h4>
          <div className="row wrap">
            {faces.map((f) => (
              <button
                key={f.faceId}
                className="chip face-chip"
                onClick={() => onPickFace(f)}
                onMouseEnter={() => onHoverFace(f.faceId)}
                onMouseLeave={() => onHoverFace(null)}
                onFocus={() => onHoverFace(f.faceId)}
                onBlur={() => onHoverFace(null)}
                aria-label={f.personName ? t('people.faceOf', { name: f.personName }) : t('people.faceUnknown')}
              >
                {f.personName || t('people.unknown')}
              </button>
            ))}
          </div>
          {/* faces of a video come from several frames: there is no picture to draw their boxes on */}
          {media.type !== 'video' && (
            <>
              <label className="check small-text">
                <input type="checkbox" checked={showFaces} onChange={onToggleFaces} /> {t('people.showBoxes')}
              </label>
              <p className="muted small-text">{t('people.clickFace')}</p>
            </>
          )}
        </div>
      )}
      {detail.isLoading && (!readOnly || hideMap) && <p className="muted">{t('common.loading')}</p>}
      {!hideMap && typeof lat === 'number' && typeof lon === 'number' && (
        <div className="info-map">
          <Suspense fallback={null}>
            <MiniMap lat={lat} lon={lon} />
          </Suspense>
          {placeText && (
            <div className="info-place">
              <Icon name="map" size={14} />
              {place?.countryCode && place.city ? (
                <Link to={`/search?countryCode=${encodeURIComponent(place.countryCode)}&city=${encodeURIComponent(place.city)}`} onClick={onClose}>{placeText}</Link>
              ) : (
                <span>{placeText}</span>
              )}
            </div>
          )}
          <div className="muted small-text">
            {lat.toFixed(5)}, {lon.toFixed(5)}
          </div>
          <button className="btn small" onClick={() => onShowOnMap(lat, lon)}>
            <Icon name="map" size={16} /> {t('info.showOnMap')}
          </button>
        </div>
      )}
    </aside>
  )
}
