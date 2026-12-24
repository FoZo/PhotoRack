import { useQuery, useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { api, personThumbUrl } from '../api/api'
import { errorMessage } from '../api/client'
import type { Face } from '../api/types'
import { useI18n } from '../i18n'
import { useToast } from '../state/toast'
import { Dialog } from './Dialog'
import { ErrorState, Spinner } from './common'
import { Icon } from './Icon'

interface Props {
  face: Face
  onClose: () => void
}

/** Reassigns one detected face: pick an existing person, create a new one, or unassign. */
export function FaceAssignDialog({ face, onClose }: Props) {
  const { t } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const [filter, setFilter] = useState('')
  const [name, setName] = useState('')
  const [busy, setBusy] = useState(false)
  const q = useQuery({ queryKey: ['people', 'all'], queryFn: () => api.people({ hidden: true }) })
  const people = (q.data?.people ?? []).filter((p) => p.name.toLowerCase().includes(filter.trim().toLowerCase()))

  const run = async (body: { personId: number | null } | { newPersonName: string }) => {
    setBusy(true)
    try {
      await api.assignFace(face.faceId, body)
      toast.success(t('people.faceUpdated'))
      await qc.invalidateQueries({ queryKey: ['media'] })
      await qc.invalidateQueries({ queryKey: ['people'] })
      await qc.invalidateQueries({ queryKey: ['person'] })
      onClose()
    } catch (e) {
      toast.error(errorMessage(e))
      setBusy(false)
    }
  }

  // this face becomes the picture of its person (the round photo on the people pages)
  const makeCover = async () => {
    if (face.personId === null) return
    setBusy(true)
    try {
      await api.updatePerson(face.personId, { coverFaceId: face.faceId })
      toast.success(t('people.photoSet'))
      await qc.invalidateQueries({ queryKey: ['people'] })
      await qc.invalidateQueries({ queryKey: ['person'] })
      onClose()
    } catch (e) {
      toast.error(errorMessage(e))
      setBusy(false)
    }
  }

  return (
    <Dialog
      open
      onClose={onClose}
      title={face.personName ? t('people.faceOf', { name: face.personName }) : t('people.faceUnknown')}
      footer={
        <>
          {face.personId !== null && (
            <button className="btn danger" disabled={busy} onClick={() => void run({ personId: null })}>{t('people.unassign')}</button>
          )}
          {face.personId !== null && (
            <button className="btn" disabled={busy} onClick={() => void makeCover()}>
              <Icon name="user" size={16} /> {t('people.usePhoto')}
            </button>
          )}
          <span className="grow" />
          <button className="btn" onClick={onClose}>{t('common.cancel')}</button>
        </>
      }
    >
      <form
        className="row"
        onSubmit={(e) => {
          e.preventDefault()
          if (name.trim()) void run({ newPersonName: name.trim() })
        }}
      >
        <label className="field grow">
          <span>{t('people.newPerson')}</span>
          <input value={name} onChange={(e) => setName(e.target.value)} placeholder={t('people.namePlaceholder')} maxLength={80} />
        </label>
        <button className="btn primary self-end" disabled={busy || !name.trim()}>
          <Icon name="plus" size={16} /> {t('common.create')}
        </button>
      </form>
      <h3 className="subhead">{t('people.existing')}</h3>
      {q.isLoading ? (
        <Spinner />
      ) : q.isError ? (
        <ErrorState error={q.error} onRetry={() => void q.refetch()} />
      ) : (
        <>
          <input type="search" className="person-find" aria-label={t('people.search')} placeholder={t('people.search')} value={filter} onChange={(e) => setFilter(e.target.value)} />
          <ul className="list person-pick">
            {people.map((p) => (
              <li key={p.id}>
                <button className="list-btn" disabled={busy || p.id === face.personId} onClick={() => void run({ personId: p.id })}>
                  <img className="person-mini" src={personThumbUrl(p)} alt="" loading="lazy" />
                  <span className="grow">{p.name || t('people.unnamed')}</span>
                  <span className="muted small-text">{p.faceCount}</span>
                  {p.id === face.personId && <Icon name="check" size={16} />}
                </button>
              </li>
            ))}
            {people.length === 0 && <li className="muted">{t('people.noMatch')}</li>}
          </ul>
        </>
      )}
    </Dialog>
  )
}
