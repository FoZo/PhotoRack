import { globalLang } from '../i18n'
import { API, ApiError, handleStatus, parseError, request } from './client'
import type { Scope } from '../lib/scope'
import type {
  AclEntry, AclRuleInput, AdminSettings, ProcessingSettings, ProcessingStatus, DedupeSettings, DedupeStatus, DedupeJob, BackupDevice, BackupRestore, BackupRun, BackupSnapshot, BackupTask, BackupTaskNew, BackupTaskSettings, ServerBackup, CoverFolder, AdminStatus, StorageStatus, Album, AlbumFolder, AlbumImport, AlbumShare, Folder, AllowedIps, AppInfo, AuditEntry, NotifyChannelInput, NotifyEvent, PowAnswer, SecuritySettings, SecurityStatus, Bucket, BrowseResult, ConflictPolicy,
  DevelopRecipe, DevelopSettings, DevelopState, EditOp, EffectiveAccess, Face, FilmLook, FormatsResponse, Group, GroupRef, LoginResponse, MapPoint, Media, MediaDetail, MetaInfo,
  MeResponse, Memory, MoveResult, Person, PlaceCountry, CastLinkInfo, PlaybackInfo,
  VideoQuality, PublicInfo, PublicLink, ReceivedShare, Right,
  PrivacyInfo, SessionInfo, Settings, Share, TrashItem, User, UserRef, Vault, VaultBrowse, VaultItem, ExifDetail, NameSuggestion, InboxItem, PasskeyInfo,
} from './types'

export type { Scope } from '../lib/scope'
export type TypeFilter = '' | 'image' | 'video'
export type Sort = 'name' | 'date' | 'size'
export type Order = 'asc' | 'desc'

/** Files per request when many go into a vault. */
const VAULT_IMPORT_BATCH = 10

const j = <T>(method: string, path: string, body?: unknown, quiet = false) =>
  request<T>(path, { method, body, quiet })

export const api = {
  // auth
  login: (username: string, password: string, captcha?: PowAnswer) =>
    request<LoginResponse>('/auth/login', { method: 'POST', body: { username, password, client: 'web', captcha }, quiet: true }),
  loginTotp: (mfaToken: string, code: string) =>
    request<LoginResponse>('/auth/login/totp', { method: 'POST', body: { mfaToken, code }, quiet: true }),
  logout: () => j<void>('POST', '/auth/logout', undefined, true),
  loginAsEnd: () => j<void>('POST', '/auth/login-as/end', undefined, true),
  me: () => request<MeResponse>('/auth/me', { quiet: true }),
  changePassword: (currentPassword: string, newPassword: string) =>
    j<void>('POST', '/auth/password', { currentPassword, newPassword }),
  allowedIps: () => request<AllowedIps>('/auth/allowed-ips'),
  saveAllowedIps: (password: string, allowedIps: string[]) =>
    request<AllowedIps>('/auth/allowed-ips', { method: 'PUT', body: { password, allowedIps } }),
  loginEmailResend: (mfaToken: string) =>
    request<{ sentTo: string }>('/auth/login/email', { method: 'POST', body: { mfaToken }, quiet: true }),
  emailMfaSetup: (password: string, email: string) =>
    request<{ sentTo: string }>('/auth/email-2fa/setup', { method: 'POST', body: { password, email } }),
  emailMfaEnable: (code: string) =>
    request<{ recoveryCodes: string[] }>('/auth/email-2fa/enable', { method: 'POST', body: { code } }),
  emailMfaSend: () => request<{ sentTo: string }>('/auth/email-2fa/send', { method: 'POST' }),
  passkeyLoginBegin: () =>
    request<{ token: string; options: { publicKey: Record<string, unknown> } }>('/auth/passkey/login/begin', { method: 'POST', quiet: true }),
  passkeyLoginFinish: (token: string, credential: unknown) =>
    request<LoginResponse>('/auth/passkey/login/finish', { method: 'POST', body: { token, credential, client: 'web' }, quiet: true }),
  passkeys: () => request<{ passkeys: PasskeyInfo[]; info: { available: boolean; rpId?: string; origin?: string } }>('/auth/passkeys'),
  passkeyRegisterBegin: (password: string, code: string) =>
    request<{ publicKey: Record<string, unknown> }>('/auth/passkeys/register/begin', { method: 'POST', body: { password, code } }),
  passkeyRegisterFinish: (name: string, credential: unknown) =>
    request<PasskeyInfo>('/auth/passkeys/register/finish', { method: 'POST', body: { name, credential } }),
  passkeyRename: (id: number, name: string) => j<void>('PATCH', `/auth/passkeys/${id}`, { name }),
  passkeyDelete: (id: number) => j<void>('DELETE', `/auth/passkeys/${id}`),
  totpSetup: (password: string) =>
    request<{ secret: string; otpauthUrl: string; qrPng: string }>('/auth/totp/setup', { method: 'POST', body: { password } }),
  totpEnable: (code: string) =>
    request<{ recoveryCodes: string[] }>('/auth/totp/enable', { method: 'POST', body: { code } }),
  totpDisable: (password: string, code: string) => j<void>('POST', '/auth/totp/disable', { password, code }),
  totpRecovery: (password: string, code: string) =>
    request<{ recoveryCodes: string[] }>('/auth/totp/recovery-codes', { method: 'POST', body: { password, code } }),
  sessions: () => request<SessionInfo[]>('/auth/sessions'),
  revokeOtherSessions: () => request<{ revoked: number }>('/auth/sessions/revoke-others', { method: 'POST' }),
  revokeSession: (id: string | number) => j<void>('DELETE', `/auth/sessions/${id}`),

  // settings / meta
  settings: () => request<Settings>('/me/settings'),
  saveSettings: (s: Partial<Settings>) => request<Settings>('/me/settings', { method: 'PUT', body: s }),
  formats: () => request<FormatsResponse>('/meta/formats', { quiet: true }),
  info: () => request<MetaInfo>('/meta/info', { quiet: true }),
  privacy: () => request<PrivacyInfo>('/meta/privacy'),
  appInfo: () => request<AppInfo>('/meta/app', { quiet: true }),

  // browsing
  // recursive: the media of the folder and of every subfolder the user may read
  browse: (p: { path: string; sort?: Sort; order?: Order; offset?: number; limit?: number; type?: TypeFilter; recursive?: boolean }) =>
    request<BrowseResult>('/browse', { query: { ...p, recursive: p.recursive ? 'true' : undefined, lang: globalLang() } }),
  buckets: (scope: Scope, type: TypeFilter) =>
    request<{ buckets: Bucket[] }>('/timeline/buckets', { query: { scope, type } }),
  // A month is fetched page by page (the server caps each page); nextOffset says whether more follow.
  timeline: async (month: string, scope: Scope, type: TypeFilter) => {
    const all: Media[] = []
    let offset = 0
    for (;;) {
      const d = await request<{ media: Media[]; nextOffset?: number | null }>('/timeline', {
        query: { month, scope, type, offset: offset || undefined, limit: 5000 },
      })
      all.push(...d.media)
      if (d.nextOffset == null || d.media.length === 0) break
      offset = d.nextOffset
    }
    return { media: all }
  },
  search: (p: { q?: string; from?: string; to?: string; type?: TypeFilter; favorite?: boolean; scope?: Scope; offset?: number; limit?: number; personId?: number | string; countryCode?: string; city?: string }) =>
    request<{ media: Media[]; total: number }>('/search', { query: { ...p, favorite: p.favorite ? 'true' : undefined } }),
  favorites: (offset: number, limit: number) =>
    request<{ media: Media[]; total: number; folders: Folder[] }>('/favorites', { query: { offset, limit } }),
  setFolderFavorite: (path: string, fav: boolean) => j<void>(fav ? 'PUT' : 'DELETE', '/folders/favorite', { path }),
  mediaCoverFolders: (id: number) => request<{ folders: CoverFolder[] }>(`/media/${id}/cover-folders`),
  setFolderCover: (path: string, mediaId: number) => j<void>('PUT', '/folders/cover', { path, mediaId }),
  clearFolderCover: (path: string) => request<void>('/folders/cover', { method: 'DELETE', query: { path } }),
  memories: () => request<{ memories: Memory[] }>('/memories'),
  map: (scope: Scope) => request<{ points: MapPoint[] }>('/map', { query: { scope } }),
  places: (scope: Scope) => request<{ countries: PlaceCountry[] }>('/places', { query: { scope } }),

  // media
  media: (id: number) => request<MediaDetail>(`/media/${id}`),
  setFavorite: (id: number, fav: boolean) => j<void>(fav ? 'PUT' : 'DELETE', `/media/${id}/favorite`),
  /** direct: codecs this browser decodes itself, see lib/codecs.ts */
  playback: (id: number, direct?: string, quality?: VideoQuality) => request<PlaybackInfo>(`/media/${id}/playback`, { query: { direct, quality } }),
  // convert: the converted copy of a video, after the TV could not play its original
  castLink: (id: number, convert = false) => request<CastLinkInfo>(`/media/${id}/cast`, { method: 'POST', quiet: true, query: { convert: convert ? '1' : undefined } }),
  edit: (id: number, saveMode: 'overwrite' | 'copy', ops: EditOp[]) =>
    request<Media>(`/media/${id}/edit`, { method: 'POST', body: { saveMode, ops } }),
  develop: (id: number) => request<DevelopState>(`/media/${id}/develop`),
  developSave: (id: number, settings: DevelopSettings) =>
    request<{ media: Media; replaced: boolean }>(`/media/${id}/develop`, { method: 'POST', body: { settings } }),
  films: async () => (await request<{ films: FilmLook[] }>('/develop/films')).films,
  filmAdd: (file: File) => request<FilmLook>('/develop/films', { method: 'POST', raw: file, query: { name: file.name } }),
  filmDelete: (id: string) => j<void>('DELETE', `/develop/films/${id}`),
  developRecipes: async () => (await request<{ recipes: DevelopRecipe[] }>('/develop/recipes')).recipes,
  developRecipeSave: (name: string, settings: DevelopSettings) => j<DevelopRecipe>('POST', '/develop/recipes', { name, settings }),
  developRecipeDelete: (id: number) => j<void>('DELETE', `/develop/recipes/${id}`),
  /** The preview JPEG of the settings (a blob; the caller makes an object URL). */
  /** A preview JPEG, and the size of the full image when the server knows it. */
  developPreview: async (id: number, settings: DevelopSettings, signal?: AbortSignal): Promise<{ blob: Blob; full: [number, number] | null }> => {
    const res = await fetch(`${API}/media/${id}/develop/preview`, {
      method: 'POST',
      credentials: 'include',
      headers: { 'X-PhotoRack-Request': '1', 'Content-Type': 'application/json' },
      body: JSON.stringify({ settings }),
      signal,
    })
    if (!res.ok) {
      const err = await parseError(res)
      handleStatus(err)
      throw err
    }
    const m = /^(\d+)x(\d+)$/.exec(res.headers.get('X-Full-Size') ?? '')
    return { blob: await res.blob(), full: m ? [Number(m[1]), Number(m[2])] : null }
  },
  /** A part of the RAW rendered at full size; the region is in fractions of the image. */
  developDetail: async (id: number, settings: DevelopSettings, region: { x: number; y: number; w: number; h: number }, signal?: AbortSignal): Promise<Blob> => {
    const res = await fetch(`${API}/media/${id}/develop/detail`, {
      method: 'POST',
      credentials: 'include',
      headers: { 'X-PhotoRack-Request': '1', 'Content-Type': 'application/json' },
      body: JSON.stringify({ settings, region }),
      signal,
    })
    if (!res.ok) {
      const err = await parseError(res)
      handleStatus(err)
      throw err
    }
    return res.blob()
  },
  patchMedia: (id: number, takenAt: string) => request<Media>(`/media/${id}`, { method: 'PATCH', body: { takenAt } }),

  // fs
  mkdir: (path: string) => j<unknown>('POST', '/fs/mkdir', { path }),
  rename: (path: string, newName: string) => request<{ path: string }>('/fs/rename', { method: 'POST', body: { path, newName } }),
  move: (paths: string[], destination: string, conflict: ConflictPolicy = 'rename') =>
    request<MoveResult>('/fs/move', { method: 'POST', body: { paths, destination, conflict } }),
  copy: (paths: string[], destination: string, conflict: ConflictPolicy = 'rename') =>
    request<MoveResult>('/fs/copy', { method: 'POST', body: { paths, destination, conflict } }),
  remove: (paths: string[]) => request<{ trashed: number }>('/fs/delete', { method: 'POST', body: { paths } }),
  download: (paths: string[]) => request<{ url: string }>('/fs/download', { method: 'POST', body: { paths } }),
  downloadAlbum: (albumId: number) => request<{ url: string }>('/fs/download', { method: 'POST', body: { albumId } }),

  // trash
  trash: () => request<{ items: TrashItem[] }>('/trash'),
  restore: (ids: string[]) => request<{ restored: number }>('/trash/restore', { method: 'POST', body: { ids } }),
  purge: (ids: string[]) => request<{ purged: number }>('/trash/purge', { method: 'POST', body: { ids } }),

  // sharing
  lookupUsers: (q: string) => request<UserRef[]>('/users/lookup', { query: { q } }),
  lookupGroups: (q: string) => request<GroupRef[]>('/groups/lookup', { query: { q } }),
  shares: () => request<Share[]>('/shares'),
  createShare: (path: string, to: { username: string } | { groupId: number }, rights: Right[]) =>
    request<Share>('/shares', { method: 'POST', body: { path, ...to, rights } }),
  updateShare: (id: number | string, rights: Right[]) =>
    request<Share>(`/shares/${id}`, { method: 'PATCH', body: { rights } }),
  deleteShare: (id: number | string) => j<void>('DELETE', `/shares/${id}`),
  receivedShares: () => request<ReceivedShare[]>('/shares/received'),
  links: () => request<PublicLink[]>('/links'),
  createLink: (b: { path?: string; albumId?: number; expiresAt?: string | null; password?: string; allowDownload: boolean }) =>
    request<PublicLink>('/links', { method: 'POST', body: b }),
  updateLink: (id: number | string, b: { expiresAt?: string | null; password?: string; allowDownload?: boolean }) =>
    request<PublicLink>(`/links/${id}`, { method: 'PATCH', body: b }),
  deleteLink: (id: number | string) => j<void>('DELETE', `/links/${id}`),

  // albums
  albums: (scope: 'mine' | 'shared' | 'all' = 'all') => request<Album[]>('/albums', { query: { scope } }),
  createAlbum: (b: { name: string; description?: string; mediaIds?: number[] }) => request<Album>('/albums', { method: 'POST', body: b }),
  /** Without `albums` only reports what would be found. */
  /** Without albums a preview. user: another user to import for (needs full access). */
  importAlbums: (file: Blob, albums?: number[], user?: number) =>
    request<{ albums: AlbumImport[] }>('/albums/import', { method: 'POST', raw: file, query: { albums: albums?.join(','), user } }),
  album: (id: number | string, p: { offset?: number; limit?: number; order?: Order } = {}) =>
    request<{ album: Album; media: Media[]; total: number }>(`/albums/${id}`, { query: p }),
  updateAlbum: (id: number, b: { name?: string; description?: string; coverId?: number }) =>
    request<Album>(`/albums/${id}`, { method: 'PATCH', body: b }),
  deleteAlbum: (id: number) => j<void>('DELETE', `/albums/${id}`),
  albumAdd: (id: number, mediaIds: number[]) => request<{ added: number }>(`/albums/${id}/items`, { method: 'POST', body: { mediaIds } }),
  albumLinkFolder: (id: number, path: string, recursive: boolean) =>
    request<AlbumFolder>(`/albums/${id}/folders`, { method: 'POST', body: { path, recursive } }),
  albumUnlinkFolder: (id: number, sourceId: number) => j<void>('DELETE', `/albums/${id}/folders/${sourceId}`),
  albumAddFolderItems: (id: number, paths: string[], recursive: boolean) =>
    request<{ added: number }>(`/albums/${id}/folder-items`, { method: 'POST', body: { paths, recursive } }),
  albumRemove: (id: number, mediaIds: number[]) => request<{ removed: number }>(`/albums/${id}/items/remove`, { method: 'POST', body: { mediaIds } }),
  albumShares: (id: number) => request<AlbumShare[]>(`/albums/${id}/shares`),
  createAlbumShare: (id: number, to: { username: string } | { groupId: number }, permission: 'read' | 'write') =>
    request<AlbumShare>(`/albums/${id}/shares`, { method: 'POST', body: { ...to, permission } }),
  updateAlbumShare: (id: number, shareId: number, permission: 'read' | 'write') =>
    request<AlbumShare>(`/albums/${id}/shares/${shareId}`, { method: 'PATCH', body: { permission } }),
  deleteAlbumShare: (id: number, shareId: number) => j<void>('DELETE', `/albums/${id}/shares/${shareId}`),

  // people
  /** Without `limit` every person; `total` counts the people matching, `unnamed` those without a name. */
  people: (p: { hidden?: boolean; named?: boolean; scope?: Scope; offset?: number; limit?: number } = {}) =>
    request<{ people: Person[]; total: number; unnamed: number }>('/people', {
      query: { hidden: p.hidden ? 'true' : undefined, named: p.named ? 'true' : undefined, scope: p.scope === 'library' ? 'library' : undefined, offset: p.offset, limit: p.limit },
    }),
  person: (id: number | string, offset = 0, limit = 200, scope?: Scope, o: { order?: 'asc' | 'desc'; albums?: boolean } = {}) =>
    request<{ person: Person; media: Media[]; total: number; albums?: Record<string, { id: number; name: string }[]>; nameSuggestions?: NameSuggestion[] }>(`/people/${id}`, {
      query: { offset, limit, scope: scope === 'library' ? 'library' : undefined, order: o.order === 'asc' ? 'asc' : undefined, albums: o.albums ? '1' : undefined },
    }),
  updatePerson: (id: number, b: { name?: string; hidden?: boolean; coverFaceId?: number }) =>
    request<Person>(`/people/${id}`, { method: 'PATCH', body: b }),
  inbox: (limit = 50) => request<{ items: InboxItem[]; unread: number }>('/inbox', { query: { limit } }),
  inboxUnread: () => request<{ unread: number }>('/inbox/unread'),
  inboxRead: (b: { ids?: number[]; all?: boolean }) => request<void>('/inbox/read', { method: 'POST', body: b }),
  inboxClear: () => request<void>('/inbox', { method: 'DELETE' }),
  mergePeople: (id: number, sourceIds: number[]) => request<Person>(`/people/${id}/merge`, { method: 'POST', body: { sourceIds } }),
  /** People who may be the same person, most similar first. */
  similarPeople: (id: number | string, scope?: Scope) =>
    request<{ people: (Person & { similarity: number })[] }>(`/people/${id}/similar`, { query: { scope: scope === 'library' ? 'library' : undefined } }),
  /** Remembers that two people are different persons (no longer suggested). */
  notSamePerson: (id: number, personId: number) => request<void>(`/people/${id}/not-same`, { method: 'POST', body: { personId } }),
  mediaFaces: (id: number) => request<Face[]>(`/media/${id}/faces`),
  assignFace: (faceId: number, b: { personId: number | null } | { newPersonName: string }) =>
    request<Face>(`/faces/${faceId}`, { method: 'PATCH', body: b }),

  // public
  publicInfo: (token: string) => request<PublicInfo>(`/public/${encodeURIComponent(token)}`, { quiet: true }),
  publicUnlock: (token: string, password: string) =>
    request<void>(`/public/${encodeURIComponent(token)}/unlock`, { method: 'POST', body: { password }, quiet: true }),
  publicBrowse: (token: string, path: string, offset = 0, limit = 200, sort?: Sort, order?: Order) =>
    request<BrowseResult>(`/public/${encodeURIComponent(token)}/browse`, { query: { path, offset, limit, sort, order }, quiet: true }),
  publicPlayback: (token: string, id: number, direct?: string, quality?: VideoQuality) =>
    request<PlaybackInfo>(`/public/${encodeURIComponent(token)}/media/${id}/playback`, { quiet: true, query: { direct, quality } }),
  publicDownload: (token: string, paths: string[]) =>
    request<{ url: string }>(`/public/${encodeURIComponent(token)}/download`, { method: 'POST', body: { paths }, quiet: true }),

  // vaults (locked & encrypted folders). Secrets are sent with quiet:true: a wrong password must not look like a session problem.
  vaults: () => request<Vault[]>('/vaults'),
  vaultCreate: (path: string, password: string, autoLockMinutes: number) =>
    request<{ vault: Vault; recoveryKey: string }>('/vaults', { method: 'POST', body: { path, password, autoLockMinutes }, quiet: true }),
  vaultUnlock: (id: number, secret: { password: string } | { recoveryKey: string }) =>
    request<Vault>(`/vaults/${id}/unlock`, { method: 'POST', body: secret, quiet: true }),
  vaultLock: (id: number) => request<Vault>(`/vaults/${id}/lock`, { method: 'POST' }),
  vaultUpdate: (id: number, autoLockMinutes: number) => request<Vault>(`/vaults/${id}`, { method: 'PATCH', body: { autoLockMinutes } }),
  vaultPassword: (id: number, cur: { currentPassword: string } | { recoveryKey: string }, newPassword: string) =>
    request<void>(`/vaults/${id}/password`, { method: 'POST', body: { ...cur, newPassword }, quiet: true }),
  vaultRotateKey: (id: number, password: string) =>
    request<{ recoveryKey: string }>(`/vaults/${id}/recovery-key`, { method: 'POST', body: { password }, quiet: true }),
  vaultUnlockDevice: (id: number, deviceId: string, deviceKey: string, pin: string) =>
    request<Vault>(`/vaults/${id}/unlock`, { method: 'POST', body: { deviceId, deviceKey, pin }, quiet: true }),
  vaultAddDevice: (id: number, name: string, password: string, pin: string) =>
    request<{ deviceId: string; deviceKey: string }>(`/vaults/${id}/devices`, { method: 'POST', body: { name, password, pin }, quiet: true }),
  vaultRevokeDevice: (id: number, deviceId: string) => j<void>('DELETE', `/vaults/${id}/devices/${encodeURIComponent(deviceId)}`),
  vaultDecrypt: (id: number, password: string) => request<Vault>(`/vaults/${id}/decrypt`, { method: 'POST', body: { password }, quiet: true }),
  vaultDelete: (id: number, password: string) => request<void>(`/vaults/${id}`, { method: 'DELETE', body: { password }, quiet: true }),
  vaultEncryptPlaintext: (id: number) => request<Vault>(`/vaults/${id}/encrypt-plaintext`, { method: 'POST' }),
  vaultBrowse: (id: number, p: { path: string; sort?: Sort; order?: Order; offset?: number; limit?: number; type?: TypeFilter }) =>
    request<VaultBrowse>(`/vaults/${id}/browse`, { query: p }),
  vaultItem: (id: number, itemId: string) => request<VaultItem & { exif?: ExifDetail; place?: null }>(`/vaults/${id}/items/${encodeURIComponent(itemId)}`),
  vaultPlayback: (id: number, itemId: string, direct?: string, quality?: VideoQuality) =>
    request<PlaybackInfo>(`/vaults/${id}/items/${encodeURIComponent(itemId)}/playback`, { query: { direct, quality } }),
  vaultEdit: (id: number, itemId: string, saveMode: 'overwrite' | 'copy', ops: EditOp[]) =>
    request<VaultItem>(`/vaults/${id}/items/${encodeURIComponent(itemId)}/edit`, { method: 'POST', body: { saveMode, ops } }),
  vaultMkdir: (id: number, path: string) => j<unknown>('POST', `/vaults/${id}/fs/mkdir`, { path }),
  vaultRename: (id: number, path: string, newName: string) => request<{ path: string }>(`/vaults/${id}/fs/rename`, { method: 'POST', body: { path, newName } }),
  vaultMove: (id: number, paths: string[], destination: string, conflict: ConflictPolicy = 'rename') =>
    request<MoveResult>(`/vaults/${id}/fs/move`, { method: 'POST', body: { paths, destination, conflict } }),
  vaultCopy: (id: number, paths: string[], destination: string, conflict: ConflictPolicy = 'rename') =>
    request<MoveResult>(`/vaults/${id}/fs/copy`, { method: 'POST', body: { paths, destination, conflict } }),
  vaultDeleteItems: (id: number, paths: string[]) => request<{ deleted?: number }>(`/vaults/${id}/fs/delete`, { method: 'POST', body: { paths } }),
  /**
   * Encrypts files into a vault, a few per request: one request for a large selection runs into
   * timeouts. When a later request fails, the files not done come back as errors with its code.
   */
  vaultImport: async (id: number, paths: string[], mode: 'move' | 'copy', into?: string): Promise<MoveResult> => {
    const results: MoveResult['results'] = []
    for (let i = 0; i < paths.length; i += VAULT_IMPORT_BATCH) {
      try {
        results.push(...(await request<MoveResult>(`/vaults/${id}/import`, { method: 'POST', body: { paths: paths.slice(i, i + VAULT_IMPORT_BATCH), mode, into } })).results)
      } catch (e) {
        if (i === 0) throw e
        const errorCode = e instanceof ApiError ? e.code : 'network'
        results.push(...paths.slice(i).map((path) => ({ path, error: errorCode, errorCode })))
        break
      }
    }
    return { results }
  },
  vaultExport: (id: number, items: string[], destination: string, mode: 'move' | 'copy') =>
    request<MoveResult>(`/vaults/${id}/export`, { method: 'POST', body: { items, destination, mode } }),
  vaultDownload: (id: number, items: string[]) => request<{ url: string }>(`/vaults/${id}/download`, { method: 'POST', body: { items } }),

  // admin
  adminUsers: () => request<User[]>('/admin/users'),
  adminCreateUser: (b: { username: string; password: string; displayName?: string; isAdmin: boolean; quotaBytes?: number | null; groupIds?: number[] }) =>
    request<User>('/admin/users', { method: 'POST', body: b }),
  adminUpdateUser: (id: number, b: { displayName?: string; isAdmin?: boolean; disabled?: boolean; password?: string; quotaBytes?: number | null; resetTotp?: boolean; groupIds?: number[]; fullAccess?: boolean; allowedIps?: string[] }) =>
    request<User>(`/admin/users/${id}`, { method: 'PATCH', body: b }),
  adminLoginAs: (id: number) => request<void>(`/admin/users/${id}/login-as`, { method: 'POST' }),
  adminDeleteUser: (id: number, deleteFiles: boolean) =>
    request<void>(`/admin/users/${id}`, { method: 'DELETE', query: { deleteFiles } }),
  adminGroups: () => request<Group[]>('/admin/groups'),
  adminCreateGroup: (b: { name: string; memberIds: number[] }) => request<Group>('/admin/groups', { method: 'POST', body: b }),
  adminUpdateGroup: (id: number, b: { name?: string; memberIds?: number[] }) => request<Group>(`/admin/groups/${id}`, { method: 'PATCH', body: b }),
  adminDeleteGroup: (id: number) => j<void>('DELETE', `/admin/groups/${id}`),
  adminAcl: (path?: string) => request<{ entries: AclEntry[] }>('/admin/shared-acl', { query: { path } }),
  adminSaveAcl: (entries: { path: string; subject: { type: 'user' | 'group'; id: number }; rights: Right[] }[]) =>
    request<{ entries: AclEntry[] }>('/admin/shared-acl', { method: 'PUT', body: { entries } }),
  adminSaveFolderAcl: (path: string, entries: AclRuleInput[]) =>
    request<{ entries: AclEntry[] }>('/admin/shared-acl/folder', { method: 'PUT', body: { path, entries } }),
  adminEffective: (path: string) => request<EffectiveAccess>('/admin/shared-acl/effective', { query: { path } }),
  adminStatus: () => request<AdminStatus>('/admin/status'),
  adminProcessing: () => request<ProcessingStatus>('/admin/processing'),
  adminSaveProcessing: (b: ProcessingSettings) => request<ProcessingStatus>('/admin/processing', { method: 'PUT', body: b }),
  adminDedupe: () => request<DedupeStatus>('/admin/dedupe'),
  adminSaveDedupe: (b: DedupeSettings) => request<DedupeStatus>('/admin/dedupe', { method: 'PUT', body: b }),
  adminDedupeRun: (kind: 'scan' | 'merge') => request<DedupeJob>(`/admin/dedupe/run?kind=${kind}`, { method: 'POST' }),
  adminBackups: () => request<{ devices: BackupDevice[] }>('/admin/backups'),
  serverBackup: () => request<ServerBackup>('/admin/server-backup'),
  serverBackupCreate: (b: BackupTaskNew) => request<{ task: BackupTask; existing: boolean }>('/admin/server-backup/tasks', { method: 'POST', body: b }),
  serverBackupUpdate: (id: number, b: BackupTaskSettings) => request<BackupTask>(`/admin/server-backup/tasks/${id}`, { method: 'PUT', body: b }),
  serverBackupDelete: (id: number) => request<void>(`/admin/server-backup/tasks/${id}`, { method: 'DELETE' }),
  serverBackupRun: (id: number) => request<BackupRun>(`/admin/server-backup/tasks/${id}/run`, { method: 'POST' }),
  serverBackupCancel: () => request<void>('/admin/server-backup/cancel', { method: 'POST' }),
  serverBackupSnapshots: (id: number) => request<{ snapshots: BackupSnapshot[] }>(`/admin/server-backup/tasks/${id}/snapshots`),
  serverBackupRestore: (id: number, b: BackupRestore) => request<BackupRun>(`/admin/server-backup/tasks/${id}/restore`, { method: 'POST', body: b }),
  adminSettings: () => request<AdminSettings>('/admin/settings'),
  setLoginPicture: (from: File | { mediaId: number }) =>
    request<{ loginPicture: string }>('/admin/login-picture', from instanceof File ? { method: 'PUT', raw: from, query: { name: from.name } } : { method: 'PUT', body: from }),
  clearLoginPicture: () => request<void>('/admin/login-picture', { method: 'DELETE' }),
  adminSaveSettings: (b: Partial<AdminSettings>) => request<AdminSettings>('/admin/settings', { method: 'PATCH', body: b }),
  adminSecurity: () => request<SecurityStatus>('/admin/security'),
  adminSaveSecurity: (b: Partial<SecuritySettings>) => request<SecurityStatus>('/admin/security', { method: 'PATCH', body: b }),
  adminUnlock: (id: string) => request<SecurityStatus>('/admin/security/unlock', { method: 'POST', body: { id } }),
  adminSaveNotifications: (b: { enabled: boolean; lang: 'bg' | 'en'; events: Record<NotifyEvent, boolean>; channels: NotifyChannelInput[] }) =>
    request<SecurityStatus>('/admin/security/notifications', { method: 'PUT', body: b }),
  adminTestNotification: (id: string) => request<{ ok: boolean; error?: string }>(`/admin/security/notifications/${encodeURIComponent(id)}/test`, { method: 'POST' }),
  adminStorage: () => request<StorageStatus>('/admin/storage'),
  adminStorageCheck: () => request<StorageStatus>('/admin/storage/check', { method: 'POST' }),
  adminStorageAdopt: () => request<StorageStatus>('/admin/storage/adopt', { method: 'POST', body: { confirm: true } }),
  adminStorageConfirmScan: () => j<void>('POST', '/admin/storage/confirm-scan'),
  adminRescan: (path?: string) => j<void>('POST', '/admin/rescan', path ? { path } : {}),
  adminReindexFaces: () => j<void>('POST', '/admin/faces/reindex'),
  adminAudit: (offset: number, limit: number) =>
    request<{ entries: AuditEntry[]; total: number }>('/admin/audit', { query: { offset, limit } }),
}

/** URL builders for media bytes. The public variant is used on /s/:token pages. */
export interface MediaUrls {
  thumb(m: Pick<Media, 'id' | 'thumbVersion'>, size: 'sm' | 'md' | 'lg'): string
  /** The version (thumbVersion) makes an edited file a new URL, so no cache serves the old bytes. */
  original(m: Pick<Media, 'id'> & { thumbVersion?: string }, download?: boolean): string
  playback(id: number, direct?: string, quality?: VideoQuality): Promise<PlaybackInfo>
}

export function originalQuery(m: { thumbVersion?: string }, download?: boolean): string {
  const q = new URLSearchParams()
  if (m.thumbVersion) q.set('v', m.thumbVersion)
  if (download) q.set('download', '1')
  const s = q.toString()
  return s ? `?${s}` : ''
}

export const appUrls: MediaUrls = {
  thumb: (m, size) => `/api/v1/media/${m.id}/thumb/${size}?v=${encodeURIComponent(m.thumbVersion)}`,
  original: (m, download) => `/api/v1/media/${m.id}/original${originalQuery(m, download)}`,
  playback: (id, direct, quality) => api.playback(id, direct, quality),
}

export const personThumbUrl = (p: Pick<{ id: number; thumbVersion: string }, 'id' | 'thumbVersion'>) =>
  `/api/v1/people/${p.id}/thumb?v=${encodeURIComponent(p.thumbVersion)}`

export function publicUrls(token: string): MediaUrls {
  const base = `/api/v1/public/${encodeURIComponent(token)}`
  return {
    thumb: (m, size) => `${base}/media/${m.id}/thumb/${size}?v=${encodeURIComponent(m.thumbVersion)}`,
    original: (m, download) => `${base}/media/${m.id}/original${originalQuery(m, download)}`,
    playback: (id, direct, quality) => api.publicPlayback(token, id, direct, quality),
  }
}

/** Public address of the picture on the sign-in page. */
export const loginPictureUrl = (version: string) => `${API}/meta/login-picture?v=${encodeURIComponent(version)}`
