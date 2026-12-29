import { expect, it } from 'vitest'
import { directCodecs, onMobileData, videoSize } from './codecs'

it('names the codecs a browser can decode', () => {
  expect(directCodecs((t) => (t.includes('hvc1') || t.includes('av01') ? 'probably' : ''))).toBe('hevc,av1')
  expect(directCodecs(() => '')).toBeUndefined()
})

it('names video sizes by their short side', () => {
  expect(videoSize(2160, 3840)).toBe('4K')
  expect(videoSize(2560, 1440)).toBe('1440p')
})

it('knows mobile data only when the browser tells', () => {
  expect(onMobileData({ connection: { type: 'cellular' } })).toBe(true)
  expect(onMobileData({ connection: { type: 'wifi' } })).toBe(false)
  expect(onMobileData({})).toBe(false)
})
