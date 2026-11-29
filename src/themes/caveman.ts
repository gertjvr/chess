import type { BoardTheme } from '@/themes'
import { buildPieces, circle, type PieceShape } from '@/themes/pieces'
import { noise } from '@/themes/texture'

const SLAB = 'M8.5 40 L10 36.4 L14.5 34.2 L31 34.2 L35 36.6 L36.5 40 Z'

function bone(x1: number, y1: number, x2: number, y2: number): string {
  const horizontal = y1 === y2
  const half = 1.3
  const shaft = horizontal
    ? `M${x1} ${y1 - half} L${x2} ${y2 - half} L${x2} ${y2 + half} L${x1} ${y1 + half} Z`
    : `M${x1 - half} ${y1} L${x2 - half} ${y2} L${x2 + half} ${y2} L${x1 + half} ${y1} Z`
  const knob = (x: number, y: number) =>
    horizontal ? circle(x, y - 1.3, 1.5) + circle(x, y + 1.3, 1.5) : circle(x - 1.3, y, 1.5) + circle(x + 1.3, y, 1.5)
  return shaft + knob(x1, y1) + knob(x2, y2)
}

const SHAPES: Record<'P' | 'N' | 'B' | 'R' | 'Q' | 'K', PieceShape> = {
  P: {
    body:
      SLAB +
      'M22.5 17 C26.8 17 29.6 23.4 29.6 27.8 C29.6 31.8 26.6 34.6 22.5 34.6 C18.4 34.6 15.4 31.8 15.4 27.8 C15.4 23.4 18.2 17 22.5 17 Z',
    detail: 'M20.6 18.6 L22 21.4 L20.4 23.4 L21.8 25.4',
    glow: circle(25.6, 24, 1) + circle(19.4, 29, 0.9) + circle(26.4, 30.4, 1.1) + circle(23.2, 27.6, 0.7),
  },
  R: {
    body:
      SLAB +
      'M11 34.4 C10.2 30.8 11.4 27.6 14.6 27 L30.6 27 C33.8 27.6 34.8 31 34 34.4 Z' +
      'M13.2 27.4 C12.4 23.8 13.8 20.6 16.6 20 L28.6 20 C31.4 20.4 32.6 23.8 31.6 27.4 Z' +
      'M15 20.4 L14.4 10.6 L18.2 10.4 L18.6 13 L20.8 13 L21.2 10.2 L23.8 10.2 L24.2 13 L26.4 13 L26.8 10.4 L30.6 10.6 L30 20.4 Z',
    detail: 'M17 31 L19.4 30.4 M27.4 23.6 L29.4 24.2 M19 16.4 L21 17',
    accent: 'M13.4 27.2 L31.8 27.2 M15 20.2 L30 20.2',
  },
  N: {
    body:
      SLAB +
      'M15.6 34.4 L17.4 27 L18.6 24.6 L13.2 24.4 L10.4 22.8 L10.6 21.2 L15.4 21 L19.6 20.2 L17.6 19.4 L9.6 18.6 L7.6 16.6 L8.4 13 L13 10.4 L19.6 8.8 L25.4 8 L30.6 9.4 L34 13.2 L35.4 19 L34.6 26 L32.6 30.4 L33.6 34.4 Z',
    detail:
      'M9.4 18.4 L10.2 16.8 L11.2 18.6 L12.2 16.9 L13.2 18.8 L14.2 17 L15.2 19 M11 21.2 L12 22.6 L13 21.1 L14 22.6 L15 21 M24 21 L27.8 24.6 M29 13.4 L32.6 15',
    accent: 'M22.4 12.4 C24 10.8 26.6 10.8 28 12.4',
    glow: circle(25.2, 14.2, 1.3) + circle(10.6, 13.6, 0.7),
  },
  B: {
    body:
      SLAB +
      'M20.2 24.6 L24.8 24.6 L25.4 34.4 L19.6 34.4 Z' +
      'M22.5 4 L25 7.4 L26.2 10.6 L28 13.2 L28.6 17 L27.8 20.4 L25.6 23.6 L22.5 26.4 L19.4 23.6 L17.2 20.4 L16.4 17 L17 13.2 L18.8 10.6 L20 7.4 Z',
    detail: 'M22.5 6.6 L21.4 11.4 L23.4 16.2 L21.8 21 L22.5 24.4 M18.8 10.6 L21.4 11.4 M28 13.2 L23.4 16.2 M16.6 17.6 L21.8 21',
    accent: 'M19.8 27.2 L25.2 28.6 M19.8 29.6 L25.2 31',
  },

  Q: {
    body:
      SLAB +
      'M13.4 34.4 C12.6 29.6 14.6 25.4 18.6 24.8 L26.4 24.8 C30.4 25.4 32.4 29.6 31.6 34.4 Z' +
      'M22.5 25.4 L19.4 21.6 L14.4 20.6 L11.6 22.6 L11.4 19.8 L8 20 L8.8 17.6 L4.4 17.4 L3.4 14 L9 10.4 L19 13.2 L19.8 11.2 L13.8 9.6 L19.4 7.6 L20.2 4.2 L22.4 7 L25.2 8.8 L24.8 11.2 L26 13.2 L36 10.4 L41.6 14 L40.6 17.4 L36.2 17.6 L37 20 L33.6 19.8 L33.4 22.6 L30.6 20.6 L25.6 21.6 Z',
    detail: 'M9 10.4 L12.4 18.6 M36 10.4 L32.6 18.6 M19.4 8.2 L23 9.6 M17 30.4 L19.6 31.2',
    accent: 'M14.4 28 L30.6 28',
    glow: circle(22.2, 8.6, 0.8),
  },

  K: {
    body:
      SLAB +
      'M10.8 34.4 C9.8 28.6 10.8 22.8 14 20.4 C17.4 18.6 27.6 18.6 31 20.4 C34.2 22.8 35.2 28.6 34.2 34.4 Z' +
      'M14 20.6 C13 16.6 12.2 13 10.6 10 C14.4 11.4 16.4 14.6 17.4 18.8 Z' +
      'M31 20.6 C32 16.6 32.8 13 34.4 10 C30.6 11.4 28.6 14.6 27.6 18.8 Z' +
      'M19.6 18.8 C19.8 13 20.8 7.6 22.5 2.8 C24.2 7.6 25.2 13 25.4 18.8 Z' +
      bone(13.4, 19.4, 31.6, 19.4),
    detail: 'M15.4 25 L19.4 26.4 M27.6 30.6 L30.6 29.2 M21.4 12 L23.6 12.6',
    accent: 'M16.6 28 L28.4 28',
  },

}

const ground = noise({ frequency: '0.012', octaves: 4, seed: 7, rgb: [58, 40, 22], contrast: 3, cutoff: 1.25 })
const sandGrain = noise({ frequency: '0.45', octaves: 2, seed: 3, rgb: [96, 66, 34], contrast: 3, cutoff: 1.85 })
const dryGrass = noise({ frequency: '0.015 0.35', octaves: 3, seed: 11, rgb: [120, 116, 52], contrast: 4, cutoff: 2.3 })
const rockCracks = noise({ frequency: '0.035', octaves: 3, seed: 5, type: 'turbulence', rgb: [34, 34, 28], contrast: -9, cutoff: -1.15 })
const moss = noise({ frequency: '0.06', octaves: 3, seed: 9, rgb: [70, 104, 38], contrast: 4.5, cutoff: 2.55 })
const rockGrain = noise({ frequency: '0.35', octaves: 2, seed: 2, rgb: [210, 208, 190], contrast: 2.5, cutoff: 1.6 })

export const caveman: BoardTheme = {
  label: 'Caveman',
  needsLegend: true,
  boardStyle: {
    backgroundColor: '#6e5334',
    backgroundImage: ground,
    backgroundSize: '100% 100%',
    boxShadow: '0 0 0 3px #4a3622',
  },
  lightSquareStyle: {
    backgroundColor: 'rgba(222, 190, 136, 0.86)',
    backgroundImage: `radial-gradient(circle at 30% 25%, rgba(255, 240, 205, 0.35), transparent 65%), ${dryGrass}, ${sandGrain}`,
    backgroundSize: '100% 100%, 180% 180%, 100% 100%',
  },
  darkSquareStyle: {
    backgroundColor: 'rgba(118, 117, 92, 0.94)',
    backgroundImage: `${moss}, ${rockCracks}, ${rockGrain}, linear-gradient(140deg, rgba(255, 255, 255, 0.1), rgba(0, 0, 0, 0.18))`,
    backgroundSize: '160% 160%, 140% 140%, 100% 100%, 100% 100%',
    boxShadow: 'inset 2px 2px 3px rgba(255, 250, 230, 0.16), inset -2px -2px 4px rgba(0, 0, 0, 0.35)',
  },
  lightSquareNotationStyle: { color: '#5a3d20', fontWeight: 600 },
  darkSquareNotationStyle: { color: '#efe4c6', fontWeight: 600 },
  targetColor: 'rgba(52, 30, 12, 0.45)',
  pieces: buildPieces(SHAPES, {
    w: {
      fill: '#f1e4c4',
      stroke: '#3a2614',
      detail: '#9a7a52',
      accent: '#7a3b1c',
      style: { filter: 'drop-shadow(0 1.5px 1px rgba(0, 0, 0, 0.45))' },
    },
    b: {
      fill: '#38332f',
      stroke: '#0f0c0a',
      detail: '#8f857b',
      accent: '#c08544',
      style: { filter: 'drop-shadow(0 1.5px 1px rgba(0, 0, 0, 0.5))' },
    },
  }),
}
