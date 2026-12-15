// What each translation still lacks: node scripts/i18n-status.mjs [code]
// Every language must be complete (the tests check it); this lists, for one code, the keys to add with the
// English text to translate. Plural texts need every form of the language (e.g. one, few, many, other).
import { readdirSync, readFileSync } from 'node:fs'

const dir = new URL('../src/i18n/locales/', import.meta.url)
const load = (f) => JSON.parse(readFileSync(new URL(f, dir), 'utf8'))
const en = load('en.json')
const bases = Object.keys(en).filter((k) => k.endsWith('_other')).map((k) => k.slice(0, -6))
const isPlural = (k) => bases.some((b) => k.startsWith(b + '_') && /^(zero|one|two|few|many|other)$/.test(k.slice(b.length + 1)))
const only = process.argv[2]

for (const f of readdirSync(dir).filter((f) => f.endsWith('.json')).sort()) {
  const code = f.slice(0, -5)
  if (only && code !== only) continue
  const d = load(f)
  const forms = new Intl.PluralRules(code).resolvedOptions().pluralCategories
  const wanted = [...Object.keys(en).filter((k) => !isPlural(k)), ...bases.flatMap((b) => forms.map((c) => `${b}_${c}`))]
  const missing = wanted.filter((k) => !(k in d))
  console.log(`${code.padEnd(8)} ${missing.length ? `${missing.length} missing` : 'complete'}`)
  if (only) for (const k of missing) console.log(`  ${k}: ${JSON.stringify(en[k] ?? en[k.replace(/_[a-z]+$/, '_other')])}`)
}
