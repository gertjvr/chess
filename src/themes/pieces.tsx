import type { CSSProperties } from 'react'
import type { PieceRenderObject } from 'react-chessboard'

type PieceType = 'P' | 'N' | 'B' | 'R' | 'Q' | 'K'

export type PieceShape = {
  body: string
  detail?: string
  accent?: string
  glow?: string
}

export type PiecePalette = {
  fill: string
  stroke: string
  detail: string
  accent: string
  style?: CSSProperties
}

export function circle(cx: number, cy: number, r: number): string {
  return `M${cx - r} ${cy} a${r} ${r} 0 1 0 ${2 * r} 0 a${r} ${r} 0 1 0 ${-2 * r} 0 Z`
}

function Piece({ shape, palette, svgStyle }: { shape: PieceShape; palette: PiecePalette; svgStyle?: CSSProperties }) {
  return (
    <svg
      xmlns="http://www.w3.org/2000/svg"
      viewBox="0 0 45 45"
      width="100%"
      height="100%"
      style={{ ...palette.style, ...svgStyle }}
      strokeLinecap="round"
      strokeLinejoin="round"
    >
      <path d={shape.body} fill={palette.fill} stroke={palette.stroke} strokeWidth={1.5} />
      {shape.detail && <path d={shape.detail} fill="none" stroke={palette.detail} strokeWidth={1} />}
      {shape.accent && <path d={shape.accent} fill="none" stroke={palette.accent} strokeWidth={1.6} />}
      {shape.glow && <path d={shape.glow} fill={palette.accent} />}
    </svg>
  )
}

export function buildPieces(shapes: Record<PieceType, PieceShape>, palettes: Record<'w' | 'b', PiecePalette>): PieceRenderObject {
  const pieces: PieceRenderObject = {}
  for (const [color, palette] of Object.entries(palettes)) {
    for (const [type, shape] of Object.entries(shapes)) {
      pieces[`${color}${type}`] = (props) => <Piece shape={shape} palette={palette} svgStyle={props?.svgStyle} />
    }
  }
  return pieces
}
