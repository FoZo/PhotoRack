/** Fallback text for an audit action without a translation: "vault_password_change" -> "Vault: password change". */
export function humanizeAction(action: string): string {
  const words = action.replace(/_/g, ' ')
  if (action.startsWith('vault_')) return `Vault: ${words.slice(6)}`
  return words.charAt(0).toUpperCase() + words.slice(1)
}

/** Translated label for an audit action; unknown actions get the humanized raw name. */
export function auditLabel(action: string, translate: (key: string) => string): string {
  const key = `audit.${action}`
  const s = translate(key)
  return s !== key ? s : humanizeAction(action)
}
