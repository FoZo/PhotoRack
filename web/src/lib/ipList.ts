/** Splits a text box with addresses or ranges (new lines, spaces, commas) into entries. */
export const splitIps = (text: string): string[] => text.split(/[\s,;]+/).filter(Boolean)
