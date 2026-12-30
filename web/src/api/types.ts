import type { ThemeColors } from '../lib/palette'

export type Right = 'read' | 'create' | 'edit' | 'move' | 'delete' | 'share'

/** Effective rights of the caller on a folder or media item. */
export type RightsObj = Record<Right, boolean>

export interface GroupRef {
  id: number
  name: string
}

export interface User {
  id: number
  username: string
  displayName: string
  isAdmin: boolean
  totpEnabled: boolean
  /** Two-step verification by e-mail: where the codes go; "" when not used. */
  mfaEmail?: string
  disabled: boolean
  createdAt: string
  quotaBytes: number | null
  usedBytes: number
  groups?: GroupRef[]
  hasPasskey?: boolean
  /** The only addresses the account may be used from; empty = everywhere. */
  allowedIps?: string[]
  /** Superuser flag set (see "Full access" in ARCHITECTURE.md). */
  fullAccess?: boolean
  /** Actually effective: signed in with a passkey, or the authenticator app is on. */
  fullAccessActive?: boolean
}

export interface PrivacyInfo {
  fullAccessUsers: { id: number; username: string; displayName: string; active: boolean }[]
}

export interface VaultRef {
  id: number
  locked: boolean
}

export interface VaultJob {
  type: 'encrypt' | 'decrypt'
  progress: number
  error: string | null
}

export interface VaultDevice {
  id: string
  name: string
  createdAt: string
  lastUsedAt: string | null
  /** Unlocks with a PIN or pattern on that device or browser. */
  pin?: boolean
}

export interface Vault {
  id: number
  path: string
  name: string
  locked: boolean
  autoLockMinutes: number
  createdAt: string
  itemCount: number | null
  job: VaultJob | null
  plaintextFound?: number
  devices?: VaultDevice[]
}

export interface VaultItem {
  id: string
  vaultId: number
  path: string
  name: string
  type: MediaType
  ext: string
  category: MediaCategory
  mime: string
  size: number
  width: number | null
  height: number | null
  durationMs: number | null
  takenAt: string
  modifiedAt: string
  thumbVersion: string
}

export interface VaultFolder {
  path: string
  name: string
  itemCount: number
  coverId: string | null
  coverThumbVersion: string | null
}

export interface VaultBrowse {
  path: string
  name: string
  breadcrumbs: Breadcrumb[]
  folders: VaultFolder[]
  media: VaultItem[]
  total: number
}

export interface Group {
  id: number
  name: string
  builtin: boolean
  memberCount: number
  members: UserRef[]
}

export type MediaType = 'image' | 'video'
export type MediaCategory = 'image' | 'raw' | 'video'
export type Permission = 'read' | 'write' | 'none'

export interface Media {
  id: number
  /** null when the item is reachable only through an album shared with the caller. */
  path: string | null
  name: string
  type: MediaType
  ext: string
  category: MediaCategory
  mime: string
  size: number
  width: number | null
  height: number | null
  durationMs: number | null
  takenAt: string
  modifiedAt: string
  favorite: boolean
  hasRaw: boolean
  rawId: number | null
  thumbVersion: string
  permission: Permission
  rights?: RightsObj
}

export interface Exif {
  make?: string | null
  model?: string | null
  lens?: string | null
  iso?: number | null
  exposureTime?: string | null
  fNumber?: number | null
  focalLength?: number | null
  latitude?: number | null
  longitude?: number | null
  videoCodec?: string | null
  orientation?: number | null
}

export interface Place {
  country: string | null
  countryCode: string | null
  region: string | null
  city: string | null
}

export interface FaceBox {
  x: number
  y: number
  width: number
  height: number
}

export interface Face {
  faceId: number
  box: FaceBox
  personId: number | null
  personName: string | null
}

export interface MediaDetail extends Media {
  exif: Exif
  place?: Place | null
  folderPath: string | null
  albums?: { id: number; name: string }[]
  faces?: Face[]
}

export interface Folder {
  path: string
  name: string
  itemCount: number
  folderCount: number
  coverId: number | null
  coverThumbVersion: string | null
  /** The cover was chosen by hand (otherwise it is picked automatically). */
  coverCustom?: boolean
  modifiedAt: string
  permission: Permission
  shared: boolean
  /** The caller marked this folder as favorite. */
  favorite?: boolean
  rights?: RightsObj
  /** Set on the root folder of a vault. */
  vault?: VaultRef | null
}

/** A folder on a photo's branch whose cover the caller may set to that photo. */
export interface CoverFolder {
  path: string
  name: string
  isCover: boolean
}

export interface Breadcrumb {
  name: string
  path: string
}

export interface BrowseResult {
  path: string
  name: string
  permission: Permission
  rights?: RightsObj
  breadcrumbs: Breadcrumb[]
  folders: Folder[]
  media: Media[]
  total: number
}

export type RawPairs = 'jpeg' | 'raw' | 'both'

export interface Settings {
  visibleExtensions: string[] | null
  hideRawDuplicates: boolean // follows rawPairs; kept for older apps
  /** Which file of a RAW + JPEG/HEIC/... pair (same name, same folder) is shown. */
  rawPairs: RawPairs
  language: string // a code from LANGS; empty until the account first signs in
  backupFolder: string
  defaultView: 'timeline' | 'folders'
  /** Colors of the interface (lib/palette.ts); missing on servers before 1.16.0. */
  theme?: ThemeColors
}

export interface MeResponse {
  user: User
  enrollmentRequired: boolean
  settings: Settings
  /** The administrator who is signed in as this user. */
  actingBy?: { username: string; displayName: string } | null
}

export interface LoginResponse {
  mfaRequired?: boolean
  mfaToken?: string
  /** How the second step's code comes: the authenticator app or e-mail. */
  mfaMethod?: 'totp' | 'email'
  /** With e-mail: the (partly hidden) address the code was sent to. */
  sentTo?: string
  /** With e-mail: why the code was not sent (mail_failed, mail_not_configured, too_many_requests). */
  mailError?: string
  user?: User
  enrollmentRequired?: boolean
}

export interface PasskeyInfo {
  id: number
  name: string
  createdAt: string
  lastUsedAt: string | null
  /** Kept in a password manager or the phone's account (available on its other devices). */
  synced: boolean
}

export interface SessionInfo {
  id: string | number
  client: string
  deviceName: string
  ip: string
  userAgent: string
  createdAt: string
  lastSeenAt: string
  current: boolean
}

export interface FormatsResponse {
  categories: { key: MediaCategory; extensions: string[] }[]
}

export interface Bucket {
  month: string
  count: number
}

export interface Memory {
  yearsAgo: number
  date: string
  media: Media[]
}

export interface MapPoint {
  id: number
  lat: number
  lon: number
  thumbVersion: string
}

export interface TrashItem {
  id: string
  name: string
  originalPath: string
  isDir: boolean
  size: number
  deletedAt: string
  mediaType: MediaType | null
}

export interface UserRef {
  id: number
  username: string
  displayName: string
}

export interface Share {
  id: number | string
  path: string
  rights: Right[]
  createdAt: string
  granteeType: 'user' | 'group'
  grantee: UserRef | null
  granteeGroup: GroupRef | null
}

export interface ReceivedShare {
  id: number | string
  name: string
  owner: UserRef
  rights: RightsObj
  permission: Permission
  path: string
  viaGroup: GroupRef | null
}

export interface PublicLink {
  id: number | string
  path: string | null
  albumId?: number | null
  token: string
  url: string
  expiresAt: string | null
  hasPassword: boolean
  allowDownload: boolean
  createdAt: string
  views: number
}

export interface PublicInfo {
  name: string
  isFolder: boolean
  isAlbum?: boolean
  requiresPassword: boolean
  allowDownload: boolean
  expiresAt: string | null
  browse?: BrowseResult
}

/** POST /media/{id}/cast: what a TV is sent for one item. */
export interface CastLinkInfo {
  status: 'ready' | 'processing'
  url?: string
  path?: string
  mime?: string
  title?: string
  image?: boolean
  progress?: number
  /** the original of a video browsers may not play (HEVC): the TV may still play it */
  direct?: boolean
}

export interface PlaybackInfo {
  status: 'ready' | 'processing' | 'failed'
  url?: string
  mime?: string
  progress?: number
  /** The original, not playable everywhere: ask again without codecs when it does not play. */
  direct?: boolean
  /** Which one this is of a large video that can be had both as its original and as a smaller copy. */
  quality?: 'original' | '1080'
}

/** What to ask for: the original (default), the smaller copy, or the smaller copy only when it is ready. */
export type VideoQuality = 'original' | '1080' | 'auto'

export interface MoveResult {
  results: { path: string; newPath?: string; error?: string; errorCode?: string }[]
}

export type ConflictPolicy = 'rename' | 'skip' | 'overwrite'

export type EditOp =
  | { op: 'rotate'; degrees: 90 | 180 | 270 }
  | { op: 'flip'; direction: 'horizontal' | 'vertical' }
  | { op: 'crop'; x: number; y: number; width: number; height: number }
  | { op: 'adjust'; brightness: number; contrast: number; saturation: number }
  | { op: 'resize'; maxEdge: number }
  | { op: 'trim'; startMs: number; endMs: number }
  | { op: 'mute' }

export interface AclSubject {
  type: 'user' | 'group'
  id: number
  name?: string
}

export interface AclEntry {
  id: number
  path: string
  subject: AclSubject
  rights: Right[]
  missing: boolean
}

export interface AclRuleInput {
  subject: { type: 'user' | 'group'; id: number }
  rights: Right[]
}

export interface EffectiveUser {
  id: number
  username: string
  displayName: string
  rights: Right[]
  traverseOnly: boolean
  source: { path: string; subject: AclSubject } | null
}

export interface EffectiveAccess {
  path: string
  users: EffectiveUser[]
}

export interface Album {
  id: number
  name: string
  description: string
  owner: UserRef
  coverId: number | null
  coverThumbVersion: string | null
  itemCount: number
  startDate: string | null
  endDate: string | null
  createdAt: string
  updatedAt: string
  permission: 'owner' | 'write' | 'read'
  shared: boolean
  /** Linked folder sources visible to the caller (live content). */
  folders?: AlbumFolder[]
}

/** A folder linked to an album: its media are part of the album while the link exists. */
/** Album of a Synology Photos export: what was found of it here. */
export interface AlbumImport {
  id: number
  name: string
  owner: string
  items: number
  found: number
  /** A few files that were not found. */
  missing: string[]
  exists: boolean
  albumId?: number
  added: number
}

export interface AlbumFolder {
  id: number
  name: string
  /** The caller's virtual path ("" when it cannot be addressed). */
  path: string
  recursive: boolean
  /** The folder is gone (or no longer usable); the link stays until removed. */
  missing: boolean
  /** Full folder object for rendering a card; only set by GET /albums/{id}. */
  folder: Folder | null
}

export interface AlbumShare {
  id: number
  permission: 'read' | 'write'
  granteeType: 'user' | 'group'
  grantee: UserRef | null
  granteeGroup: GroupRef | null
  createdAt: string
}

export interface Person {
  id: number
  name: string
  faceCount: number
  hidden: boolean
  coverFaceId: number | null
  thumbVersion: string
}

export interface PlaceCity {
  city: string
  region: string | null
  count: number
  coverId: number | null
  coverThumbVersion: string | null
  lat: number
  lon: number
}

export interface PlaceCountry {
  countryCode: string
  country: string
  count: number
  coverId: number | null
  coverThumbVersion: string | null
  lat: number
  lon: number
  cities: PlaceCity[]
}

export interface AppInfo {
  android: { available: boolean; version?: string; versionCode?: number; size?: number; sha256?: string; url?: string }
  ios: { url: string | null }
}

export interface MetaInfo {
  name: string
  version: string
  commit?: string
  buildDate?: string
  apiMajor?: number
  storageOk?: boolean
  require2fa: boolean
  /** Version of the picture on the sign-in page, "" = none. */
  loginPicture?: string
  /** passkeys: the host name passkeys belong to; "" when they are off (the address is not https). */
  features?: { faces?: boolean; rawEditor?: boolean; emailCodes?: boolean; passkeys?: string }
}

/** RAW editor settings (server/internal/develop/settings.go): sliders are -100..100 unless noted. */
export interface DevelopSettings {
  temperature: number
  tint: number
  /** Stops, -5..5. */
  exposure: number
  contrast: number
  highlights: number
  shadows: number
  whites: number
  blacks: number
  vibrance: number
  saturation: number
  /** 0..100. */
  sharpen: number
  /** 0..100. */
  denoise: number
  curves: { rgb: [number, number][]; r: [number, number][]; g: [number, number][]; b: [number, number][] }
  /** Per color band (red, orange, yellow, green, aqua, blue, purple, magenta). */
  hsl: { hue: number[]; saturation: number[]; luminance: number[] }
  /** ID of a film look (a color table on the server), '' = none. */
  film: string
  /** Strength of the film look, 0..100. */
  filmAmount: number
}

export interface FilmLook {
  id: string
  name: string
  /** own: added by an administrator. */
  group: 'color' | 'bw' | 'own'
}

/** A look the user saved in the RAW editor. */
export interface DevelopRecipe {
  id: number
  name: string
  settings: DevelopSettings
}

export interface DevelopState {
  /** The RAW file's name. */
  name: string
  settings: DevelopSettings
  /** Whether settings were saved before. */
  saved: boolean
  /** The JPEG made by the last save, while it still exists. */
  output: Media | null
}

export interface StorageWarning {
  code: string
  severity: 'info' | 'warning' | 'error'
  message: string
}

export interface StorageVolume {
  path: string
  mountPoint: string
  fsType: string
  source: string
  readOnly: boolean
  writable: boolean
  persistence: 'persistent' | 'not_persistent' | 'unknown'
  persistenceReason: string | null
  freeBytes: number
  totalBytes: number
  freePercent: number
  lowSpace: boolean
}

export type MarkerState = 'ok' | 'missing' | 'mismatch' | 'unreadable'

export interface StorageStatus {
  checkedAt: string
  level: 'ok' | 'warning' | 'error'
  container: boolean
  instanceId: string | null
  safeMode: { active: boolean; reason: string | null; message: string | null }
  scanGuard: { removed: number; total: number; percent: number; since: string } | null
  markers: { db: string | null; data: MarkerState; state: MarkerState }
  data: StorageVolume
  state: StorageVolume
  warnings: StorageWarning[]
}

/** Sign-in captcha: a proof of work, see lib/pow.ts. */
export interface PowChallenge {
  salt: string
  expires: number
  bits: number
  count: number
  sig: string
}
export interface PowAnswer extends PowChallenge {
  nonces: number[]
}

export type CaptchaMode = 'off' | 'auto' | 'always'
export type ChannelKind = 'email' | 'ntfy' | 'pushover' | 'webhook'
export type ChannelSecret = 'token' | 'password' | 'header'
export const NOTIFY_EVENTS = ['newLogin', 'sessionIp', 'failures', 'account', 'login', 'links', 'backup'] as const
export type NotifyEvent = (typeof NOTIFY_EVENTS)[number]

/** Secrets are write-only: missing = keep the stored one, '' = remove it. */
export interface NotifyChannelInput {
  id?: string
  kind: ChannelKind
  enabled: boolean
  url?: string
  method?: 'POST' | 'GET'
  header?: string
  token?: string
  user?: string
  host?: string
  port?: number
  security?: 'starttls' | 'tls' | 'none'
  username?: string
  password?: string
  from?: string
  to?: string
}
export interface NotifyChannel extends NotifyChannelInput {
  id: string
  secrets: ChannelSecret[]
  lastSentAt: string | null
  lastError?: string
  lastErrorAt: string | null
}
export interface LoginLock {
  id: string
  ip?: string
  username?: string
  until: string
}
export interface SecuritySettings {
  maxFailures: number
  lockMinutes: number
  captcha: CaptchaMode
  blockedIps: string[]
}
export interface SecurityStatus extends SecuritySettings {
  locks: LoginLock[]
  yourIp: string
  notifications: { enabled: boolean; lang: 'bg' | 'en'; events: Record<NotifyEvent, boolean>; channels: NotifyChannel[] }
}

export interface AdminSettings {
  checkUpdates: boolean
  /** faces are searched in videos too (from 1.11.0) */
  faceVideos?: boolean
}

export type ProcessingMode = 'always' | 'window' | 'paused'

export interface ProcessingSettings {
  workers: number
  lowPriority: boolean
  mode: ProcessingMode
  from: string
  to: string
}

export interface ProcessingStatus extends ProcessingSettings {
  maxWorkers: number
  defaultWorkers: number
  cpuLimit: number
  running: boolean
  serverTime: string
  timeZone: string
}

export type DedupeMode = 'auto' | 'reflink' | 'off'

export interface DedupeSettings {
  mode: DedupeMode
  allowCopy: boolean
  mergeUploads: boolean
}

export interface DedupeJob {
  running: boolean
  kind: '' | 'scan' | 'merge'
  started: number
  finished?: number
  error?: string
  groups: number
  files: number
  bytes: number
  unhashed: number
  done: number
  merged: number
  hardlinks: number
  saved: number
  already: number
  skipped: number
  failed: number
}

export interface DedupeStatus {
  settings: DedupeSettings
  caps: { fs: string; reflink: boolean; hardlink: boolean; dedupe: boolean }
  job: DedupeJob
}

export interface BackupDevice {
  userId: number
  username: string
  displayName: string
  device: string
  folder: string
  appVersion: string
  status: 'finished' | 'failed' | 'cancelled'
  message: string
  onDevice: number
  backedUp: number
  uploaded: number
  already: number
  placed: number
  failed: number
  errors: { name: string; error: string }[]
  startedAt: string | null
  finishedAt: string | null
  updatedAt: string
}

export type BackupKind = 'folder' | 'sftp' | 's3'

export interface BackupTarget {
  path?: string
  host?: string
  port?: number
  user?: string
  endpoint?: string
  bucket?: string
  region?: string
  accessKey?: string
}

/** What can be changed later; the destination and the encryption cannot. */
export interface BackupTaskSettings {
  name: string
  enabled: boolean
  photos: boolean
  vaults: boolean
  at: string
  /** 0 = Sunday, -1 = every day */
  weekday: number
  keepDaily: number
  keepWeekly: number
  keepMonthly: number
  /** MB/s, 0 = no limit */
  limitMB: number
}

export interface BackupTaskNew extends BackupTaskSettings {
  kind: BackupKind
  target: BackupTarget
  encrypted: boolean
  password?: string
  sshPassword?: string
  secretKey?: string
}

export interface BackupRun {
  id: number
  taskId: number
  kind: 'backup' | 'merge' | 'replace'
  scheduled: boolean
  status: 'running' | 'ok' | 'warning' | 'failed' | 'cancelled'
  snapshot: string
  result: Record<string, number>
  error: string
  startedAt: string
  finishedAt: string | null
}

export interface BackupTask extends BackupTaskSettings {
  id: number
  kind: BackupKind
  target: BackupTarget
  encrypted: boolean
  nextRunAt: string | null
  lastRun: BackupRun | null
  lastSuccess: string | null
}

export interface ServerBackup {
  available: boolean
  tasks: BackupTask[]
  runs: BackupRun[]
  running: (BackupRun & { phase: string; percent: number; done: number; total: number; speed: number; secondsLeft: number; cancelable: boolean }) | null
  restarting: boolean
  serverTime: string
  timeZone: string
  sshKey?: string
  proxied?: boolean
  folder?: { path: string; ready: boolean; error: string | null; freeBytes: number; totalBytes: number }
}

export interface BackupSnapshot {
  id: string
  time: string
  bytes: number
  files: number
  photos: boolean
}

export interface BackupRestore {
  snapshot: string
  mode: 'merge' | 'replace'
  files: boolean
  albums: boolean
  favorites: boolean
  people: boolean
  shares: boolean
  password: string
}

export interface AdminStatus {
  version: string
  commit?: string
  buildDate?: string
  schema?: { current: number; latest: number; lastBackup: { file: string; at: string; fromSchema: number; toSchema: number } | null }
  uptimeSec: number
  media: { images: number; videos: number; raw: number; totalBytes: number }
  queue: { metadata: number; thumbnails: number; hash: number; transcode: number }
  scan: { running: boolean; lastFullScanAt: string | null; lastDurationMs: number | null }
  tools: Record<string, string>
  disk: { dataFreeBytes: number; dataTotalBytes: number }
  faces?: { enabled: boolean; mlReachable: boolean; detected: number; queue: number }
}

export interface AuditEntry {
  id: number
  time: string
  userId: number | null
  username: string
  ip: string
  action: string
  target: string
  details: string
}

export interface UploadInit {
  status: 'created' | 'exists' | 'skipped'
  uploadId?: string
  chunkSize?: number
  offset?: number
  media?: Media
}

export type ExifDetail = Exif

/** The caller's own address restriction (GET/PUT /auth/allowed-ips). */
export interface AllowedIps {
  allowedIps: string[]
  yourIp: string
}

/** A name another member of the user's groups gave to the same person (same faces). */
export interface NameSuggestion {
  name: string
  by: string
  faces: number
}

/** One of the user's notifications (the bell). Items of the same event join while unread (count). */
export interface InboxItem {
  id: number
  kind: 'share' | 'album_share' | 'new_people' | 'shared_add' | 'link_opened' | string
  data: Record<string, string | number | undefined>
  count: number
  createdAt: string
  updatedAt: string
  read: boolean
}
