const P: Record<string, string> = {
  menu: 'M4 6h16|M4 12h16|M4 18h16',
  pause: 'M8 5v14|M16 5v14',
  expand: 'M14 4h6v6|M20 4l-7 7|M10 20H4v-6|M4 20l7-7',
  help: 'M12 4a8 8 0 1 0 0 16 8 8 0 0 0 0-16z|M9.5 9.5a2.5 2.5 0 1 1 3.5 2.3c-.7.4-1 .9-1 1.7|M12 17h.01',
  close: 'M6 6l12 12|M18 6L6 18',
  search: 'M11 4a7 7 0 1 0 0 14 7 7 0 0 0 0-14z|M21 21l-4.5-4.5',
  upload: 'M12 16V4|M7 9l5-5 5 5|M4 16v3a1 1 0 0 0 1 1h14a1 1 0 0 0 1-1v-3',
  download: 'M12 4v12|M7 11l5 5 5-5|M4 16v3a1 1 0 0 0 1 1h14a1 1 0 0 0 1-1v-3',
  timeline: 'M4 5h16v14H4z|M4 16l5-5 4 4 3-3 4 4|M9 9h.01',
  folder: 'M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z',
  folderPlus: 'M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z|M12 10v6|M9 13h6',
  heart: 'M12 20s-7-4.4-7-10a4 4 0 0 1 7-2.6A4 4 0 0 1 19 10c0 5.6-7 10-7 10z',
  clock: 'M12 4a8 8 0 1 0 0 16 8 8 0 0 0 0-16z|M12 8v4l3 2',
  map: 'M12 21s-6-5.5-6-11a6 6 0 0 1 12 0c0 5.5-6 11-6 11z|M12 8a2 2 0 1 0 0 4 2 2 0 0 0 0-4z',
  users: 'M9 11a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7z|M2.5 20a6.5 6.5 0 0 1 13 0|M16 4.3a3.5 3.5 0 0 1 0 6.4|M18 14a6.5 6.5 0 0 1 3.5 6',
  trash: 'M4 7h16|M10 11v6|M14 11v6|M6 7l1 12a1 1 0 0 0 1 1h8a1 1 0 0 0 1-1l1-12|M9 7V4h6v3',
  settings: 'M4 7h10|M18 7h2|M4 17h2|M10 17h10|M16 4v6|M8 14v6',
  shield: 'M12 3l8 3v6c0 4.5-3.4 8-8 9-4.6-1-8-4.5-8-9V6z',
  check: 'M5 12l5 5 9-10',
  plus: 'M12 5v14|M5 12h14',
  minus: 'M5 12h14',
  left: 'M15 6l-6 6 6 6',
  right: 'M9 6l6 6-6 6',
  down: 'M6 9l6 6 6-6',
  up: 'M6 15l6-6 6 6',
  info: 'M12 4a8 8 0 1 0 0 16 8 8 0 0 0 0-16z|M12 11v5|M12 8h.01',
  edit: 'M4 20l4-1 11-11-3-3L5 16z|M14 6l3 3',
  rotateCw: 'M20 11a8 8 0 1 0-2.3 5.7|M20 4v7h-7',
  rotateCcw: 'M4 11a8 8 0 1 1 2.3 5.7|M4 4v7h7',
  flipH: 'M12 3v18|M8 7L3 17h5z|M16 7l5 10h-5z',
  flipV: 'M3 12h18|M7 8l5-5 5 5z|M7 16l5 5 5-5z',
  share: 'M6 9.5a2.5 2.5 0 1 0 0 5 2.5 2.5 0 0 0 0-5z|M18 4.5a2.5 2.5 0 1 0 0 5 2.5 2.5 0 0 0 0-5z|M18 14.5a2.5 2.5 0 1 0 0 5 2.5 2.5 0 0 0 0-5z|M8.2 10.8l7.6-4.6|M8.2 13.2l7.6 4.6',
  link: 'M10 14a4 4 0 0 0 5.7 0l3-3a4 4 0 0 0-5.7-5.7l-1 1|M14 10a4 4 0 0 0-5.7 0l-3 3a4 4 0 0 0 5.7 5.7l1-1',
  copy: 'M9 9h11v11H9z|M5 15V4h10',
  move: 'M3 12h15|M13 7l5 5-5 5|M21 5v14',
  sun: 'M12 8a4 4 0 1 0 0 8 4 4 0 0 0 0-8z|M12 2v2|M12 20v2|M2 12h2|M20 12h2|M5 5l1.5 1.5|M17.5 17.5L19 19|M5 19l1.5-1.5|M17.5 6.5L19 5',
  moon: 'M20 14.5A8 8 0 0 1 9.5 4 8 8 0 1 0 20 14.5z',
  play: 'M8 5l11 7-11 7z',
  cast: 'M2 8V6a2 2 0 0 1 2-2h16a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2h-6|M2 12a9 9 0 0 1 8 8|M2 16a5 5 0 0 1 4 4|M2 20h.01',
  zoomIn: 'M11 4a7 7 0 1 0 0 14 7 7 0 0 0 0-14z|M21 21l-4.5-4.5|M8 11h6|M11 8v6',
  logout: 'M10 4H5v16h5|M15 8l4 4-4 4|M9 12h10',
  calendar: 'M4 6h16v14H4z|M4 10h16|M8 3v4|M16 3v4',
  crop: 'M7 3v14h14|M3 7h14v14',
  lock: 'M6 11h12v9H6z|M8 11V8a4 4 0 0 1 8 0v3',
  key: 'M8 15a4 4 0 1 1 3.9-5H21v3h-2v2h-3v-2h-4.1A4 4 0 0 1 8 15z',
  dots: 'M5 12h.01|M12 12h.01|M19 12h.01',
  volumeOff: 'M5 9v6h4l5 4V5L9 9z|M17 9l5 6|M22 9l-5 6',
  volume: 'M5 9v6h4l5 4V5L9 9z|M17 8a5 5 0 0 1 0 8',
  scissors: 'M6 4a2 2 0 1 0 0 4 2 2 0 0 0 0-4z|M6 16a2 2 0 1 0 0 4 2 2 0 0 0 0-4z|M7.5 7.5L20 18|M7.5 16.5L20 6',
  sliders: 'M4 6h16|M4 12h16|M4 18h16|M9 4v4|M15 10v4|M8 16v4',
  external: 'M14 4h6v6|M20 4l-9 9|M18 14v5H5V6h5',
  raw: 'M4 6h16v12H4z|M8 10v4|M8 10h2a1 1 0 0 1 0 2H8|M13 14l1.5-4 1.5 4',
  eye: 'M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12z|M12 10a2 2 0 1 0 0 4 2 2 0 0 0 0-4z',
  globe: 'M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18z|M3 12h18|M12 3c3 3 3 15 0 18|M12 3c-3 3-3 15 0 18',
  warn: 'M12 4l9 16H3z|M12 10v4|M12 17h.01',
  fullscreen: 'M4 9V4h5|M20 9V4h-5|M4 15v5h5|M20 15v5h-5',
  bell: 'M6 16V11a6 6 0 0 1 12 0v5l1.5 2h-15z|M10 20.5a2 2 0 0 0 4 0',
  user: 'M12 4a4 4 0 1 0 0 8 4 4 0 0 0 0-8z|M4.5 20a7.5 7.5 0 0 1 15 0',
  refresh: 'M20 11a8 8 0 1 0-2.3 5.7|M20 4v7h-7',
  camera: 'M4 8h3l2-3h6l2 3h3v11H4z|M12 10a3.5 3.5 0 1 0 0 7 3.5 3.5 0 0 0 0-7z',
  sidebar: 'M4 5h16v14H4z|M9 5v14',
  box: 'M4 8l8-4 8 4v8l-8 4-8-4z|M4 8l8 4 8-4|M12 12v8',
}

export type IconName = keyof typeof P

export function Icon({ name, size = 20, filled = false, className }: { name: IconName; size?: number; filled?: boolean; className?: string }) {
  const d = P[name] ?? ''
  return (
    <svg
      className={className}
      width={size}
      height={size}
      viewBox="0 0 24 24"
      fill={filled ? 'currentColor' : 'none'}
      stroke="currentColor"
      strokeWidth={1.8}
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
      focusable="false"
    >
      {d.split('|').map((seg, i) => (
        <path key={i} d={seg} />
      ))}
    </svg>
  )
}
