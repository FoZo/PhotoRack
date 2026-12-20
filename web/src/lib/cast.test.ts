import { describe, expect, it } from 'vitest'
import { castSupported, castUrl } from './cast'

const chrome = 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/140.0.0.0 Safari/537.36'
const firefox = 'Mozilla/5.0 (X11; Linux x86_64; rv:140.0) Gecko/20100101 Firefox/140.0'

describe('cast', () => {
  it('needs Chrome or Edge on a secure page', () => {
    expect(castSupported({ isSecureContext: true, navigator: { userAgent: chrome } })).toBe(true)
    expect(castSupported({ isSecureContext: true, navigator: { userAgent: chrome + ' Edg/140.0' } })).toBe(true)
    expect(castSupported({ isSecureContext: false, navigator: { userAgent: chrome } })).toBe(false)
    expect(castSupported({ isSecureContext: true, navigator: { userAgent: firefox } })).toBe(false)
  })
  it('sends the TV this site\'s own address', () => {
    expect(castUrl('https://photos.home', { status: 'ready', path: '/api/v1/cast/T', url: 'https://base.example/api/v1/cast/T' })).toBe('https://photos.home/api/v1/cast/T')
    expect(castUrl('https://photos.home', { status: 'ready', url: 'https://base.example/api/v1/cast/T' })).toBe('https://base.example/api/v1/cast/T')
    expect(castUrl('https://photos.home', { status: 'processing' })).toBeNull()
  })
})
