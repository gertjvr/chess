import type { BoardTheme } from '@/themes'
import { buildPieces, circle, type PieceShape } from '@/themes/pieces'
import { noise } from '@/themes/texture'

const SLAB = 'M9 40 L10.5 36 L15 34.2 L30 34.2 L34.5 36 L36 40 Z'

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
      'M18.5 18.5 L26.5 18.5 L28 22 L27 25 L30.5 29 L31.5 34.2 L13.5 34.2 L14.5 29 L18 25 L17 22 Z' +
      'M22.5 8 L26.2 9.3 L28.2 12.6 L27.8 16.2 L25.4 18.8 L21.4 19.2 L18.2 17 L16.9 13.4 L18.6 10 Z',
    detail: 'M24.5 10.5 L23.2 13.4 L24.8 15.4 M16 30 L19 31.5',
    accent: 'M17.6 25 L27.4 25',
  },
  R: {
    body:
      SLAB +
      'M12 34.2 L13.6 30 L14.6 17 L12.4 15.4 L12.6 8.6 L16.8 8.4 L17.2 11.8 L20.2 11.8 L20.6 8.4 L24.6 8.4 L25 11.8 L28 11.8 L28.4 8.4 L32.6 8.6 L32.6 15.4 L30.4 17 L31.4 30 L33 34.2 Z',
    detail: 'M14.6 17 L30.4 17 M14.3 23.2 L30.8 23.2 M22.3 17 L21.8 23.2 M18.2 23.2 L18.6 30 M26.8 23.2 L26.4 30 M13.8 30 L31.4 30',
  },
  N: {
    body:
      SLAB +
      'M14 34.2 L15 28 L19 22.4 L18 20.4 L13 22.8 L10 21.2 L9.4 18 L15 12 L16.8 7.6 L19 10.4 L20.2 6.8 L23 10 L28 11.4 L32 16 L33.6 23 L32 30 L32.6 34.2 Z',
    detail: 'M28 11.4 L26.8 14 L30 15 L28.8 17.6 L32.2 19.2 M19 22.4 L22 19.4',
    glow: circle(18, 13.8, 1.3) + circle(11.6, 19.4, 0.8),
  },
  B: {
    body:
      SLAB +
      'M18.5 28 L26.5 28 L28 31 L27.2 34.2 L17.8 34.2 L17 31 Z' +
      'M22.5 8 L27 13 L29.5 19.5 L28 25 L25.5 28 L19.5 28 L17 25 L15.5 19.5 L18 13 Z' +
      circle(22.5, 6.2, 2),
    detail: 'M19.5 15 L21.5 17 M24.5 21.5 L27 22.5 M18.5 22.5 L20 25',
    accent: 'M25.6 13.6 L20.6 20.6 M17 31 L28 31',
  },
  Q: {
    body:
      SLAB +
      'M13 23 L32 23 L30.2 28 L32 34.2 L13 34.2 L14.8 28 Z' +
      'M12 23.4 L9.4 11.8 L16.6 19.2 L16 8.6 L20.6 18.2 L22.5 7 L24.4 18.2 L29 8.6 L28.4 19.2 L35.6 11.8 L33 23.4 Z' +
      circle(9.4, 11, 1.8) +
      circle(16, 8, 1.8) +
      circle(22.5, 6.4, 1.8) +
      circle(29, 8, 1.8) +
      circle(35.6, 11, 1.8),
    detail: 'M16 31 L18.5 32.2 M27 30.2 L29 31.6',
    accent: 'M14.8 28 L30.2 28',
  },
  K: {
    body:
      SLAB +
      'M14 23 L31 23 L29.6 28 L31.6 34.2 L13.4 34.2 L15.4 28 Z' +
      'M14 23.2 L15.2 18.2 L19 15.2 L26 15.2 L29.8 18.2 L31 23.2 Z' +
      bone(22.5, 4.5, 22.5, 15) +
      bone(17.5, 8.8, 27.5, 8.8),
    detail: 'M19.5 18 L21.5 19.6 M16 31 L18.5 32.2',
    accent: 'M15.4 28 L29.6 28',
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
  needsLegend: false,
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
