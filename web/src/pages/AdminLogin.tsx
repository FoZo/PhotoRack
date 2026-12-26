import { useQueryClient } from '@tanstack/react-query'
import { useRef, useState } from 'react'
import { api } from '../api/api'
import { ApiError, errorMessage } from '../api/client'
import type { MetaInfo } from '../api/types'
import { Icon } from '../components/Icon'
import { useI18n } from '../i18n'
import { useMetaInfo } from '../state/features'
import { useToast } from '../state/toast'
import { LoginScene } from './Auth'

/** Admin > Sign-in page: its background picture. */
export function LoginPageTab() {
  const { t } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const picture = useMetaInfo().data?.loginPicture ?? ''
  const input = useRef<HTMLInputElement>(null)
  const [busy, setBusy] = useState(false)
  const change = async (what: () => Promise<string>) => {
    setBusy(true)
    try {
      const v = await what()
      qc.setQueryData<MetaInfo>(['meta-info'], (old) => (old ? { ...old, loginPicture: v } : old))
      toast.success(v ? t('loginPic.set') : t('loginPic.removed'))
    } catch (e) {
      toast.error(e instanceof ApiError && (e.status === 400 || e.status === 413) ? t('loginPic.bad') : errorMessage(e))
    }
    setBusy(false)
  }
  return (
    <div className="card stack">
      <h3>{t('loginPic.title')}</h3>
      <div className="login-preview"><LoginScene picture={picture} /></div>
      <p className="muted small-text">{t('loginPic.hint')}</p>
      <div className="row wrap">
        <input
          ref={input}
          type="file"
          accept="image/*,.heic,.heif,.avif"
          hidden
          onChange={(e) => {
            const f = e.target.files?.[0]
            e.target.value = ''
            if (f) void change(async () => (await api.setLoginPicture(f)).loginPicture)
          }}
        />
        <button className="btn primary" disabled={busy} onClick={() => input.current?.click()}><Icon name="upload" size={16} /> {busy ? t('common.loading') : t('loginPic.upload')}</button>
        {picture && <button className="btn" disabled={busy} onClick={() => void change(async () => { await api.clearLoginPicture(); return '' })}>{t('loginPic.remove')}</button>}
      </div>
    </div>
  )
}
