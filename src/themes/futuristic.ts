import type { BoardTheme } from '@/themes'
import { buildPieces, circle, type PieceShape } from '@/themes/pieces'
import { noise, svgUrl } from '@/themes/texture'

const C = 22.5

function polygon(points: Array<[number, number]>): string {
  return `M${points.map(([x, y]) => `${x.toFixed(2)} ${y.toFixed(2)}`).join(' L')} Z`
}

function regular(sides: number, radius: number, rotation = 0, inner?: number): string {
  const count = inner ? sides * 2 : sides
  return polygon(
    Array.from({ length: count }, (_, i) => {
      const angle = rotation + (i * 2 * Math.PI) / count
      const r = inner && i % 2 === 1 ? inner : radius
      return [C + r * Math.sin(angle), C - r * Math.cos(angle)]
    }),
  )
}

const SHAPES: Record<'P' | 'N' | 'B' | 'R' | 'Q' | 'K', PieceShape> = {
  P: { body: circle(C, C, 6.5), glow: circle(C, C, 2.2) },
  N: { body: regular(3, 11.5), accent: regular(3, 5.5), glow: circle(C, C, 1.4) },
  B: { body: regular(4, 13), accent: regular(4, 6.5), glow: circle(C, C, 1.6) },
  R: { body: regular(4, 13, Math.PI / 4), accent: regular(4, 6.5, Math.PI / 4), glow: circle(C, C, 1.8) },
  Q: { body: regular(8, 16, 0, 8.5), accent: regular(8, 6, 0, 3.2), glow: circle(C, C, 1.8) },
  K: {
    body: circle(C, C, 14.5),
    detail: circle(C, C, 9),
    accent: 'M22.5 9.5 V15.5 M22.5 29.5 V35.5 M9.5 22.5 H15.5 M29.5 22.5 H35.5',
    glow: circle(C, C, 3.5),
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
  needsLegend: true,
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
  targetColor: 'rgba(0, 240, 255, 0.45)',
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
