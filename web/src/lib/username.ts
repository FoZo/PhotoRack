// A username suggested from a person's name: "Георги Василев" -> "georgi.vasilev", "José" -> "jose".
// The result follows the server's rule (auth.ValidUsername): 2 to 32 of a-z 0-9 . _ -, starting with a
// letter or digit and not ending with a dot. Empty when the name gives nothing usable.

// Bulgarian Cyrillic by the official streamlined system (ъ = a, щ = sht), plus the Russian and
// Ukrainian letters that differ.
const CYRILLIC: Record<string, string> = {
  а: 'a', б: 'b', в: 'v', г: 'g', д: 'd', е: 'e', ж: 'zh', з: 'z', и: 'i', й: 'y', к: 'k', л: 'l',
  м: 'm', н: 'n', о: 'o', п: 'p', р: 'r', с: 's', т: 't', у: 'u', ф: 'f', х: 'h', ц: 'ts', ч: 'ch',
  ш: 'sh', щ: 'sht', ъ: 'a', ь: 'y', ю: 'yu', я: 'ya',
  ё: 'yo', ы: 'y', э: 'e', є: 'ye', і: 'i', ї: 'yi', ґ: 'g',
}

export const USERNAME_PATTERN = '[a-z0-9][a-z0-9._\\-]{1,31}'

export function usernameFrom(name: string): string {
  const latin = [...name.toLowerCase()].map((c) => CYRILLIC[c] ?? c).join('')
  const u = latin
    .normalize('NFD').replace(/[̀-ͯ]/g, '') // é -> e
    .replace(/\s+/g, '.')
    .replace(/[^a-z0-9._-]/g, '')
    .replace(/([._-])[._-]+/g, '$1')
    .replace(/^[._-]+/, '')
    .slice(0, 32)
    .replace(/[._-]+$/, '')
  return u.length >= 2 ? u : ''
}
