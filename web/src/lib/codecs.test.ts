import { expect, it } from 'vitest'
import { directCodecs } from './codecs'

it('names the codecs a browser can decode', () => {
  expect(directCodecs((t) => (t.includes('hvc1') || t.includes('av01') ? 'probably' : ''))).toBe('hevc,av1')
  expect(directCodecs(() => '')).toBeUndefined()
})
