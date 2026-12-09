/** Returns the ids between anchor and target (inclusive) in the given display order. */
export function rangeBetween<T>(order: T[], anchor: T, target: T): T[] {
  const a = order.indexOf(anchor)
  const b = order.indexOf(target)
  if (a < 0 || b < 0) return [target]
  const [lo, hi] = a <= b ? [a, b] : [b, a]
  return order.slice(lo, hi + 1)
}

export interface SelState<T extends string | number = number> {
  ids: Set<T>
  anchor: T | null
}

export interface ClickMods {
  shift: boolean
  toggle: boolean
}

/**
 * Computes the next selection state after clicking an item's checkbox.
 * shift: select the range from the anchor; toggle (ctrl/cmd or plain checkbox click): flip item.
 */
export function applyClick<T extends string | number>(state: SelState<T>, order: T[], id: T, mods: ClickMods): SelState<T> {
  const ids = new Set(state.ids)
  if (mods.shift && state.anchor !== null && order.includes(state.anchor)) {
    for (const x of rangeBetween(order, state.anchor, id)) ids.add(x)
    return { ids, anchor: id }
  }
  if (ids.has(id)) ids.delete(id)
  else ids.add(id)
  return { ids, anchor: id }
}

/** Select all given ids, or deselect them all if they are all already selected. */
export function toggleGroup(state: SelState, group: number[]): SelState {
  const ids = new Set(state.ids)
  const all = group.length > 0 && group.every((g) => ids.has(g))
  for (const g of group) {
    if (all) ids.delete(g)
    else ids.add(g)
  }
  return { ids, anchor: state.anchor }
}
