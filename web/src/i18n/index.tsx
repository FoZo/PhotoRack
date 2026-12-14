import { createContext, useCallback, useContext, useMemo, useState, type ReactNode } from 'react'
import { common } from './strings/common'
import { shell } from './strings/shell'
import { auth } from './strings/auth'
import { media } from './strings/media'
import { folders } from './strings/folders'
import { upload } from './strings/upload'
import { sharing } from './strings/sharing'
import { settings } from './strings/settings'
import { admin } from './strings/admin'
import { errors } from './strings/errors'
import { albums } from './strings/albums'
import { people } from './strings/people'
import { app } from './strings/app'
import { rights } from './strings/rights'
import { places } from './strings/places'
import { dnd } from './strings/dnd'
import { vault } from './strings/vault'
import { access } from './strings/access'
import { security } from './strings/security'

export type Lang = 'bg' | 'en'

const en = { ...common.en, ...shell.en, ...auth.en, ...media.en, ...folders.en, ...upload.en, ...sharing.en, ...settings.en, ...admin.en, ...errors.en, ...albums.en, ...people.en, ...app.en, ...rights.en, ...places.en, ...dnd.en, ...vault.en, ...access.en, ...security.en }
export type TKey = keyof typeof en
const bg: Record<TKey, string> = { ...common.bg, ...shell.bg, ...auth.bg, ...media.bg, ...folders.bg, ...upload.bg, ...sharing.bg, ...settings.bg, ...admin.bg, ...errors.bg, ...albums.bg, ...people.bg, ...app.bg, ...rights.bg, ...places.bg, ...dnd.bg, ...vault.bg, ...access.bg, ...security.bg }
const dicts: Record<Lang, Record<TKey, string>> = { en, bg }

export type PluralBase = TKey extends infer K ? (K extends `${infer B}_one` ? B : never) : never
export type Params = Record<string, string | number>

interface I18n {
  lang: Lang
  setLang: (l: Lang) => void
  t: (key: TKey, params?: Params) => string
  tn: (base: PluralBase, n: number, params?: Params) => string
  locale: string
  date: (iso: string | Date, opts?: Intl.DateTimeFormatOptions) => string
  dateTime: (iso: string | Date) => string
}

const Ctx = createContext<I18n | null>(null)

function interpolate(s: string, params?: Params): string {
  if (!params) return s
  return s.replace(/\{(\w+)\}/g, (_, k) => (k in params ? String(params[k]) : `{${k}}`))
}

let currentLang: Lang = 'bg'

/** Translates outside React (API error messages). Follows the language of the provider. */
export function tGlobal(key: TKey, params?: Params): string {
  return interpolate(dicts[currentLang][key] ?? key, params)
}

function initialLang(): Lang {
  const stored = localStorage.getItem('photorack_lang')
  return stored === 'en' || stored === 'bg' ? stored : 'bg'
}

export function I18nProvider({ children }: { children: ReactNode }) {
  const [lang, setLangState] = useState<Lang>(initialLang)
  const setLang = useCallback((l: Lang) => {
    localStorage.setItem('photorack_lang', l)
    document.documentElement.lang = l
    setLangState(l)
  }, [])
  const value = useMemo<I18n>(() => {
    const locale = lang === 'bg' ? 'bg-BG' : 'en-GB'
    const dict = dicts[lang]
    const t = (key: TKey, params?: Params) => interpolate(dict[key] ?? key, params)
    return {
      lang,
      setLang,
      t,
      tn: (base, n, params) => t(`${base}_${n === 1 ? 'one' : 'other'}` as TKey, { n, ...params }),
      locale,
      date: (iso, opts) => new Intl.DateTimeFormat(locale, opts ?? { dateStyle: 'medium' }).format(new Date(iso)),
      dateTime: (iso) => new Intl.DateTimeFormat(locale, { dateStyle: 'medium', timeStyle: 'short' }).format(new Date(iso)),
    }
  }, [lang, setLang])
  document.documentElement.lang = lang
  currentLang = lang
  return <Ctx.Provider value={value}>{children}</Ctx.Provider>
}

export function useI18n(): I18n {
  const v = useContext(Ctx)
  if (!v) throw new Error('I18nProvider missing')
  return v
}
