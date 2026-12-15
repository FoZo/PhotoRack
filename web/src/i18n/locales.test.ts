import { describe, expect, it } from 'vitest'

// Checks every file in ./locales against English, the reference. Every language must stay complete: a new
// text is added to all files in the same change (see docs/TRANSLATING.md), and what a file has must fit:
// known keys and the same {placeholders}.

const all = import.meta.glob<Record<string, string>>('./locales/*.json', { eager: true, import: 'default' })
const load = (f: string) => all[`./locales/${f}`]
const en = load('en.json')
const placeholders = (s: string) => [...s.matchAll(/\{(\w+)\}/g)].map((m) => m[1]).sort()
const PLURAL = /_(zero|one|two|few|many|other)$/
const files = Object.keys(all).map((p) => p.slice('./locales/'.length)).filter((f) => f !== 'en.json')
const pluralBases = Object.keys(en).filter((k) => k.endsWith('_other')).map((k) => k.slice(0, -'_other'.length))
const isPlural = (k: string) => PLURAL.test(k) && pluralBases.includes(k.replace(PLURAL, ''))

describe('translations', () => {
  it('have file names that are language codes', () => {
    for (const f of files) expect(f, f).toMatch(/^[a-z]{2,3}(-[A-Za-z0-9]{2,8})*\.json$/)
  })
  for (const f of files) {
    const code = f.slice(0, -'.json'.length)
    describe(f, () => {
      const d = load(f)
      it('has every text of English', () => {
        const missing = Object.keys(en).filter((k) => !isPlural(k) && !(k in d))
        expect(missing).toEqual([])
      })
      it('has every plural form of its language', () => {
        const forms = new Intl.PluralRules(code).resolvedOptions().pluralCategories
        const missing = pluralBases.flatMap((b) => forms.map((c) => `${b}_${c}`)).filter((k) => !(k in d))
        expect(missing).toEqual([])
      })
      it('only has keys that English has (plural forms of English plurals included)', () => {
        expect(Object.keys(d).filter((k) => !(k in en) && !isPlural(k))).toEqual([])
      })
      it('keeps the {placeholders} of the English text', () => {
        const wrong = Object.entries(d).filter(([k, v]) => {
          if (typeof v !== 'string' || v.trim() === '') return true
          const ref = en[k] ?? en[`${k.replace(PLURAL, '')}_other`]
          if (!isPlural(k)) return placeholders(v).join() !== placeholders(ref).join()
          // A plural form may leave out {n} ("one item"), but must not invent placeholders.
          const allowed = new Set(placeholders(ref))
          return placeholders(v).some((p) => !allowed.has(p))
        }).map(([k]) => k)
        expect(wrong).toEqual([])
      })
    })
  }
})
