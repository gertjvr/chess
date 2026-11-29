import type { CSSProperties } from 'react'
import {
  defaultDarkSquareNotationStyle,
  defaultDarkSquareStyle,
  defaultLightSquareNotationStyle,
  defaultLightSquareStyle,
  defaultPieces,
  type PieceRenderObject,
} from 'react-chessboard'
import type { BoardThemeId } from '@/lib/preferences'
import { caveman } from '@/themes/caveman'
import { futuristic } from '@/themes/futuristic'
import { medieval } from '@/themes/medieval'

export type BoardTheme = {
  label: string
  needsLegend: boolean
  boardStyle: CSSProperties
  lightSquareStyle: CSSProperties
  darkSquareStyle: CSSProperties
  lightSquareNotationStyle: CSSProperties
  darkSquareNotationStyle: CSSProperties
  targetColor: string
  pieces: PieceRenderObject
}

const classic: BoardTheme = {
  label: 'Classic',
  needsLegend: false,
  boardStyle: {},
  lightSquareStyle: defaultLightSquareStyle,
  darkSquareStyle: defaultDarkSquareStyle,
  lightSquareNotationStyle: defaultLightSquareNotationStyle,
  darkSquareNotationStyle: defaultDarkSquareNotationStyle,
  targetColor: 'rgba(0, 0, 0, 0.22)',
  pieces: defaultPieces,
}

export const BOARD_THEMES: Record<BoardThemeId, BoardTheme> = { classic, futuristic, caveman, medieval }
