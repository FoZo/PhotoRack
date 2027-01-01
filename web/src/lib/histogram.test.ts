import { expect, it } from 'vitest'
import { histogramOf, histogramPath, histogramTop } from './histogram'

it('counts colors and the ends', () => {
  const h = histogramOf([10, 20, 30, 255, 10, 20, 31, 255, 255, 100, 0, 255, 0, 0, 0, 255])
  expect([h.r[10], h.g[20], h.b[30], h.b[31], h.r[255]]).toEqual([2, 2, 1, 1, 1])
  expect(h.blown).toBe(0.25)
  expect(h.blocked).toBe(0.25)
})

it('is not flattened by a white sky', () => {
  const px: number[] = []
  for (let i = 0; i < 1000; i++) px.push(255, 255, 255, 255)
  for (let i = 0; i < 5; i++) px.push(90, 90, 90, 255)
  const h = histogramOf(px)
  expect(histogramTop(h)).toBe(5)
  const p = histogramPath(h.r, histogramTop(h))
  expect(p).toContain('L90 0.0')
  expect(p).toContain('L255 0.0') // cut at the top, not beyond
  expect(histogramTop(histogramOf([]))).toBe(1)
})
