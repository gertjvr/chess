import type { BoardTheme } from '@/themes'
import { buildPieces, circle, type PieceShape } from '@/themes/pieces'
import { noise, svgUrl } from '@/themes/texture'

const PEDESTAL = 'M10 40 L12 35 L33 35 L35 40 Z'
const PEDESTAL_LIGHT = 'M13 37.6 L32 37.6'

const SHAPES: Record<'P' | 'N' | 'B' | 'R' | 'Q' | 'K', PieceShape> = {
  P: {
    body: PEDESTAL + 'M20 22 L25 22 L29 35 L16 35 Z' + 'M19 19 L26 19 L25 22 L20 22 Z' + circle(22.5, 14, 5),
    accent: PEDESTAL_LIGHT + 'M18.4 29 L26.6 29',
    glow: circle(22.5, 14, 1.8),
  },
  R: {
    body:
      PEDESTAL +
      'M13 35 L15 30 L15 17 L13 15 L13 8 L17.5 8 L17.5 11 L20.5 11 L20.5 8 L24.5 8 L24.5 11 L27.5 11 L27.5 8 L32 8 L32 15 L30 17 L30 30 L32 35 Z',
    detail: 'M15 17 L30 17 M15 30 L30 30',
    accent: PEDESTAL_LIGHT,
    glow: 'M21.5 19.5 L23.5 19.5 L23.5 27 L21.5 27 Z',
  },
  N: {
    body:
      PEDESTAL +
      'M14 35 L15.5 27 L20 22 L19 20.5 L12.5 22 L9.5 19.5 L10.5 16.5 L16.5 11 L17 6.5 L20.5 9.5 L22.5 8 L29 11 L33 17 L33.5 26 L31.5 35 Z',
    detail: 'M20 22 L23 18.5',
    accent: PEDESTAL_LIGHT + 'M26 14 L30.5 19 M24.5 17.5 L29 22.5',
    glow: 'M15.2 14.4 L20 12.6 L20.6 14.4 L16 16 Z',
  },
  B: {
    body: PEDESTAL + 'M18 27 L27 27 L28 30 L26 35 L19 35 L17 30 Z' + 'M22.5 5 L28.5 14 L28.5 22 L25.5 27 L19.5 27 L16.5 22 L16.5 14 Z',
    accent: PEDESTAL_LIGHT + 'M25.6 12.6 L19.6 20.6 M17 30 L28 30',
    glow: circle(22.5, 9.6, 1.1),
  },
  Q: {
    body:
      PEDESTAL +
      'M14 35 L16 27 L13 21 L32 21 L29 27 L31 35 Z' +
      'M13 21 L10.5 11.5 L17.5 18 L16.5 8.5 L21 17.5 L22.5 6.5 L24 17.5 L28.5 8.5 L27.5 18 L34.5 11.5 L32 21 Z',
    accent: PEDESTAL_LIGHT + 'M15.6 27 L29.4 27',
    glow: circle(10.5, 10.6, 1.7) + circle(16.5, 7.6, 1.7) + circle(22.5, 5.6, 1.7) + circle(28.5, 7.6, 1.7) + circle(34.5, 10.6, 1.7),
  },
  K: {
    body: PEDESTAL + 'M14 22 L31 22 L29 27 L31 35 L14 35 L16 27 Z' + 'M14 22 L16.5 16 L28.5 16 L31 22 Z',
    detail: 'M16.5 16 L28.5 16',
    accent: PEDESTAL_LIGHT + 'M16 27 L29 27',
    glow: 'M21 3.5 L24 3.5 L24 6.5 L27 6.5 L27 9.5 L24 9.5 L24 15 L21 15 L21 9.5 L18 9.5 L18 6.5 L21 6.5 Z',
  },
}

function circuit(color: string): string {
  return svgUrl(
    `<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 100 100'>` +
      `<g fill='none' stroke='${color}' stroke-width='1.4' stroke-opacity='0.55'>` +
      `<path d='M0 30 H30 L40 40 V60 L50 70 H70 V100'/><path d='M70 0 V18 L82 30 H100'/><path d='M40 60 H22 L14 68 V82'/>` +
      `</g><g fill='${color}' fill-opacity='0.8'><circle cx='14' cy='84' r='2.4'/><circle cx='70' cy='18' r='2'/><circle cx='40' cy='40' r='1.6'/></g></svg>`,
  )
}

const brushed = noise({ frequency: '0.012 0.6', octaves: 2, seed: 4, rgb: [235, 245, 255], contrast: 1.2, cutoff: 0.55 })
const grime = noise({ frequency: '0.05', octaves: 3, seed: 8, rgb: [0, 0, 0], contrast: 2, cutoff: 0.9 })

export const futuristic: BoardTheme = {
  label: 'Futuristic',
  boardStyle: {
    backgroundColor: '#05070d',
    boxShadow: '0 0 0 2px rgba(0, 229, 255, 0.35), 0 0 22px rgba(0, 229, 255, 0.25)',
  },
  lightSquareStyle: {
    backgroundColor: '#4a5a75',
    backgroundImage: `${circuit('#00e5ff')}, ${brushed}, linear-gradient(145deg, #62728e, #3a4760)`,
    backgroundSize: '100% 100%',
    boxShadow: 'inset 0 0 0 1px rgba(0, 229, 255, 0.5), inset 0 0 12px rgba(0, 229, 255, 0.22)',
  },
  darkSquareStyle: {
    backgroundColor: '#10141f',
    backgroundImage: `${circuit('#ff3df2')}, ${grime}, linear-gradient(145deg, #1a2032, #0a0d16)`,
    backgroundSize: '100% 100%',
    boxShadow: 'inset 0 0 0 1px rgba(255, 61, 242, 0.35), inset 0 0 12px rgba(255, 61, 242, 0.16)',
  },
  lightSquareNotationStyle: { color: '#d6fbff', fontWeight: 600 },
  darkSquareNotationStyle: { color: '#ff9cf7', fontWeight: 600 },
  targetColor: 'rgba(0, 240, 255, 0.6)',
  pieces: buildPieces(SHAPES, {
    w: {
      fill: '#e9f5ff',
      stroke: '#0a1424',
      detail: '#7890ab',
      accent: '#00c8e6',
      style: { filter: 'drop-shadow(0 0 2.5px rgba(0, 229, 255, 0.8))' },
    },
    b: {
      fill: '#1c2030',
      stroke: '#ff3df2',
      detail: '#5a6178',
      accent: '#ff3df2',
      style: { filter: 'drop-shadow(0 0 2.5px rgba(255, 61, 242, 0.8))' },
    },
  }),
}
