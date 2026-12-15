import { LANGS, langName, useI18n } from '../i18n'
import { Icon } from './Icon'

/**
 * Language switch for headers: looks like a button (the language code, or globe + name) and opens the
 * browser's own list of all languages, so it works for any number of them.
 */
export function LanguageSelect({ variant = 'code', onChange }: { variant?: 'code' | 'name'; onChange?: (lang: string) => void }) {
  const { t, lang, setLang } = useI18n()
  return (
    <span className={variant === 'code' ? 'icon-btn lang-select' : 'btn small ghost lang-select'} title={t('settings.language')}>
      {variant === 'code' ? <span className="lang-code">{lang.toUpperCase()}</span> : <><Icon name="globe" size={16} /> {langName(lang)}</>}
      <select value={lang} aria-label={t('settings.language')} onChange={(e) => { setLang(e.target.value); onChange?.(e.target.value) }}>
        {LANGS.map((l) => <option key={l} value={l}>{langName(l)}</option>)}
      </select>
    </span>
  )
}
