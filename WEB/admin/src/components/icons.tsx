export const Icon = ({ d }: { d: string }) => (
  <svg className="ov-icon" viewBox="0 0 24 24" aria-hidden="true">
    <path d={d} />
  </svg>
)

export const ICONS = {
  flag: 'M5 21V4M5 5h14l-4 4 4 4H5',
  pulse: 'M3 12h4l2-6 4 12 2-6h6',
  drop: 'M12 3s6 7 6 11a6 6 0 0 1-12 0c0-4 6-11 6-11z',
  mic: 'M12 3a3 3 0 0 0-3 3v5a3 3 0 0 0 6 0V6a3 3 0 0 0-3-3zM6 11a6 6 0 0 0 12 0M12 17v4M9 21h6',
  send: 'M21 3L3 10l7 3 3 8zM10 13l11-10',
  alarm: 'M12 6a7 7 0 1 0 0 14 7 7 0 0 0 0-14zM12 9v4l2.5 2M4 6l3-3M20 6l-3-3',
  android: 'M4 18v-2a8 8 0 0 1 16 0v2zM8 9L6 6M16 9l2-3M9 14v.5M15 14v.5',
  apple: 'M12 8c-2-2-7-1-7 4 0 4 3 9 5 9 1 0 1-.5 2-.5s1 .5 2 .5c2 0 5-5 5-9 0-5-5-6-7-4zM12 7c0-2 1-4 3-4',
  tapIn: 'M14 5h5v14h-5M4 12h11M11 8l4 4-4 4',
  tapOut: 'M10 5H5v14h5M9 12h11M16 8l4 4-4 4',
  people: 'M9 5a3 3 0 1 0 0 6 3 3 0 0 0 0-6zM3 19a6 6 0 0 1 12 0M16 5.5a3 3 0 0 1 0 5.5M18 14a6 6 0 0 1 3 5',
  cap: 'M2 9l10-5 10 5-10 5zM6 11.5V17c3 3 9 3 12 0v-5.5',
  image: 'M4 5h16v14H4zM4 16l5-5 4 4 3-3 4 4M15 8.5v.5',
  check: 'M6 12.5l4 4 8-8.5',
  home: 'M4 11l8-7 8 7v9h-5v-6H9v6H4z',
  events: 'M4 6h16v14H4zM4 10h16M8 4v4M16 4v4M8 14h8M8 17h5',
  announce: 'M4 6v10l5-1 11 4V5L9 9 4 6zM7 16v4h4v-3',
  student: 'M3 5h18v14H3zM7 10h4v4H7zM14 10h4M14 14h4',
  cards: 'M9 4h6v3H9zM9 5H6v15h12V5h-3M9 12h6M9 16h6',
  search: 'M11 4a7 7 0 1 0 0 14 7 7 0 0 0 0-14zM16 16l4 4',
  bell: 'M6 16v-5a6 6 0 0 1 12 0v5l2 2H4zM10 21h4',
  plus: 'M12 5v14M5 12h14',
  ringing: 'M7 16v-5a5 5 0 0 1 10 0v5l1.500 2h-13zM10 21h4M2.500 9a8 8 0 0 1 2.500-5M21.500 9a8 8 0 0 0-2.500-5',
  pin: 'M12 21s-6-5.5-6-11a6 6 0 0 1 12 0c0 5.5-6 11-6 11zM12 8a2 2 0 1 0 0 4 2 2 0 0 0 0-4z',
  clock: 'M12 4a8 8 0 1 0 0 16 8 8 0 0 0 0-16zM12 8v4l3 2',
  left: 'M14 6l-6 6 6 6',
  right: 'M10 6l6 6-6 6',
  live: 'M12 11a1 1 0 1 0 0 2 1 1 0 0 0 0-2zM8.5 8.5a5 5 0 0 0 0 7M15.5 8.5a5 5 0 0 1 0 7M5.5 5.5a9 9 0 0 0 0 13M18.5 5.5a9 9 0 0 1 0 13',
  gate: 'M8 8a6 6 0 0 1 0 8M12 6a9.5 9.5 0 0 1 0 12M16 4a13 13 0 0 1 0 16',
  out: 'M10 5H5v14h5M15 8l4 4-4 4M19 12H9',
  church: 'M12 3v5M10 5h4M7 20v-8l5-4 5 4v8M4 20v-5l3-2M20 20v-5l-3-2M3 20h18',
  party: 'M4 20l4-11 7 7zM13 8c0-2 1-3 3-3M16 11c2-1 3-1 4 0M14 4v.5M20 7v.5',
  work: 'M4 8h16v11H4zM9 8V5h6v3M4 13h16',
  ball: 'M12 4a8 8 0 1 0 0 16 8 8 0 0 0 0-16zM4 12h16M12 4c-3 3-3 13 0 16M12 4c3 3 3 13 0 16',
  flask: 'M9 4h6M10 4v6l-5 9h14l-5-9V4M8 15h8',
}
