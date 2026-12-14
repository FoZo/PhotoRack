import { describe, expect, it } from 'vitest'
import { channelErrorKey } from './notifyError'

describe('channelErrorKey', () => {
  it('maps the errors of the server', () => {
    expect(channelErrorKey('the service answered HTTP 404')).toEqual({ key: 'sec.e.http', params: { n: '404' } })
    expect(channelErrorKey('mail server refused (sign-in): 535')).toEqual({ key: 'sec.e.auth', params: { n: '535' } })
    expect(channelErrorKey('mail server refused (recipient): 550')?.key).toBe('sec.e.smtp')
    expect(channelErrorKey('mail server (greeting): no answer in time')?.key).toBe('sec.e.timeout')
    expect(channelErrorKey('something new')).toBeNull()
  })
})
