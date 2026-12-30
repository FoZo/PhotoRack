import { createContext, useCallback, useContext, useMemo, useState, type ReactNode } from 'react'
import en from './locales/en.json'

// One file per language in ./locales, named by its language code (bg.json, de.json, pt-BR.json). English is
// the reference: it defines every key, is always loaded and fills in whatever another language has not
// translated yet. A new file is picked up by itself; see docs/TRANSLATING.md.

export type TKey = keyof typeof en
export type Lang = string
type Dict = Partial<Record<TKey, string>>

const loaders = import.meta.glob<Dict>(['./locales/*.json', '!./locales/en.json'], { import: 'default' })
const codeOf = (path: string) => path.slice('./locales/'.length, -'.json'.length)
const pathOf: Record<string, string> = Object.fromEntries(Object.keys(loaders).map((p) => [codeOf(p), p]))

/** Codes of all languages with a file, sorted. */
export const LANGS: Lang[] = ['en', ...Object.keys(pathOf)].sort()

const dicts: Record<string, Dict> = { en }

// Regional formats for dates and numbers where the bare language code would pick another region.
const LOCALE: Record<string, string> = { en: 'en-GB', bg: 'bg-BG' }
export const localeOf = (l: Lang) => LOCALE[l] ?? l

const RTL = new Set(['ar', 'fa', 'he', 'ur', 'ps', 'yi', 'dv', 'ckb', 'ug', 'sd'])
/** Writing direction of a language. */
export const dirOf = (l: Lang): 'rtl' | 'ltr' => (RTL.has(l.split('-')[0]) ? 'rtl' : 'ltr')

/** The language's own name for itself, e.g. "Deutsch" for de. */
export function langName(l: Lang): string {
  try {
    const n = new Intl.DisplayNames([l], { type: 'language' }).of(l) ?? l
    return n.charAt(0).toLocaleUpperCase(l) + n.slice(1)
  } catch {
    return l
  }
}

/** The supported language closest to code: exact, then the same base language (pt-BR -> pt, pt -> pt-BR). */
export function matchLang(code: string | null | undefined): Lang | undefined {
  if (!code) return undefined
  const lower = code.toLowerCase()
  const exact = LANGS.find((l) => l.toLowerCase() === lower)
  if (exact) return exact
  const base = lower.split('-')[0]
  return LANGS.find((l) => l.toLowerCase() === base) ?? LANGS.find((l) => l.toLowerCase().split('-')[0] === base)
}

/** Loads a language's strings (English is always there). Unknown codes load nothing. */
export async function loadLang(l: Lang): Promise<void> {
  if (dicts[l] || !pathOf[l]) return
  dicts[l] = await loaders[pathOf[l]]()
}

const STORE_KEY = 'photorack_lang'

/** The stored choice, else the browser's preferred languages, else English. */
export function initialLang(): Lang {
  const candidates = [localStorage.getItem(STORE_KEY), ...(navigator.languages ?? []), navigator.language]
  for (const c of candidates) {
    const m = matchLang(c)
    if (m) return m
  }
  return 'en'
}

let currentLang: Lang = 'en'

/** Loads the starting language before the first render, so the page does not flash in English. */
export async function initI18n(): Promise<void> {
  currentLang = initialLang()
  await loadLang(currentLang).catch(() => { currentLang = 'en' })
}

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

function lookup(l: Lang, key: TKey): string {
  return dicts[l]?.[key] ?? en[key] ?? key
}

/** The key for n of a plural: the language's own form (one, two, few, many, other) if it has it. */
function pluralKey(l: Lang, base: PluralBase, n: number): TKey {
  const form = `${base}_${new Intl.PluralRules(localeOf(l)).select(n)}` as TKey
  if (dicts[l]?.[form] !== undefined) return form
  if (dicts[l]?.[`${base}_other` as TKey] !== undefined) return `${base}_other` as TKey
  return `${base}_${n === 1 ? 'one' : 'other'}` as TKey // English
}

/** The language on screen, for requests whose answer holds names in it. */
export function globalLang(): Lang {
  return currentLang
}

/** Translates outside React (API error messages). Follows the language of the provider. */
export function tGlobal(key: TKey, params?: Params): string {
  return interpolate(lookup(currentLang, key), params)
}

export function I18nProvider({ children }: { children: ReactNode }) {
  const [lang, setLangState] = useState<Lang>(() => (dicts[currentLang] ? currentLang : 'en'))
  const setLang = useCallback((want: Lang) => {
    const l = matchLang(want)
    if (!l) return
    localStorage.setItem(STORE_KEY, l)
    void loadLang(l).then(() => setLangState(l), () => undefined)
  }, [])
  const value = useMemo<I18n>(() => {
    const locale = localeOf(lang)
    const t = (key: TKey, params?: Params) => interpolate(lookup(lang, key), params)
    return {
      lang,
      setLang,
      t,
      tn: (base, n, params) => t(pluralKey(lang, base, n), { n, ...params }),
      locale,
      date: (iso, opts) => new Intl.DateTimeFormat(locale, opts ?? { dateStyle: 'medium' }).format(new Date(iso)),
      dateTime: (iso) => new Intl.DateTimeFormat(locale, { dateStyle: 'medium', timeStyle: 'short' }).format(new Date(iso)),
    }
  }, [lang, setLang])
  document.documentElement.lang = lang
  document.documentElement.dir = dirOf(lang)
  currentLang = lang
  return <Ctx.Provider value={value}>{children}</Ctx.Provider>
}

export function useI18n(): I18n {
  const v = useContext(Ctx)
  if (!v) throw new Error('I18nProvider missing')
  return v
}
