import { useId } from 'react'
import { Monitor, Moon, Palette, Sun, type LucideIcon } from 'lucide-react'
import { RadioGroup } from 'radix-ui'
import { Button } from '@/components/ui/button'
import { Popover, PopoverContent, PopoverTrigger } from '@/components/ui/popover'
import { BOARD_THEME_IDS, usePreferences, type BoardThemeId, type ColorMode } from '@/lib/preferences'
import { BOARD_THEMES, type BoardTheme } from '@/themes'

const COLOR_MODE_OPTIONS: Array<{ value: ColorMode; label: string; Icon: LucideIcon }> = [
  { value: 'light', label: 'Light', Icon: Sun },
  { value: 'dark', label: 'Dark', Icon: Moon },
  { value: 'system', label: 'System', Icon: Monitor },
]

const LEGEND = [
  { key: 'wK', name: 'King' },
  { key: 'wQ', name: 'Queen' },
  { key: 'wR', name: 'Rook' },
  { key: 'wB', name: 'Bishop' },
  { key: 'wN', name: 'Knight' },
  { key: 'wP', name: 'Pawn' },
]

const SWATCH_SQUARES = Array.from({ length: 16 }, (_, i) => (Math.floor(i / 4) + i) % 2 === 0)

const OPTION =
  'focus-visible:ring-ring/50 rounded-md outline-none transition-colors focus-visible:ring-3 data-[state=checked]:font-medium'

export function AppearanceMenu() {
  const [preferences, setPreferences] = usePreferences()
  const colorModeId = useId()
  const boardThemeId = useId()
  const selectedTheme = BOARD_THEMES[preferences.boardTheme]

  return (
    <Popover>
      <PopoverTrigger asChild>
        <Button variant="ghost" size="icon" aria-label="Appearance">
          <Palette />
        </Button>
      </PopoverTrigger>
      <PopoverContent align="end" className="w-72 gap-4 p-3">
        <section className="flex flex-col gap-2">
          <h2 id={colorModeId} className="text-muted-foreground text-xs font-medium">
            Color mode
          </h2>
          <RadioGroup.Root
            aria-labelledby={colorModeId}
            orientation="horizontal"
            value={preferences.colorMode}
            onValueChange={(value) => setPreferences({ colorMode: value as ColorMode })}
            className="bg-muted grid grid-cols-3 gap-1 rounded-lg p-1"
          >
            {COLOR_MODE_OPTIONS.map(({ value, label, Icon }) => (
              <RadioGroup.Item
                key={value}
                value={value}
                className={`${OPTION} text-muted-foreground hover:text-foreground data-[state=checked]:bg-background data-[state=checked]:text-foreground flex h-8 items-center justify-center gap-1.5 text-xs data-[state=checked]:shadow-sm`}
              >
                <Icon className="size-3.5" />
                {label}
              </RadioGroup.Item>
            ))}
          </RadioGroup.Root>
        </section>
        <section className="flex flex-col gap-2">
          <h2 id={boardThemeId} className="text-muted-foreground text-xs font-medium">
            Board theme
          </h2>
          <RadioGroup.Root
            aria-labelledby={boardThemeId}
            orientation="horizontal"
            value={preferences.boardTheme}
            onValueChange={(value) => setPreferences({ boardTheme: value as BoardThemeId })}
            className="grid grid-cols-4 gap-1.5"
          >
            {BOARD_THEME_IDS.map((id) => (
              <RadioGroup.Item
                key={id}
                value={id}
                className={`${OPTION} hover:bg-muted data-[state=checked]:ring-primary flex flex-col items-center gap-1.5 p-1 text-xs data-[state=checked]:ring-2`}
              >
                <ThemeSwatch theme={BOARD_THEMES[id]} />
                {BOARD_THEMES[id].label}
              </RadioGroup.Item>
            ))}
          </RadioGroup.Root>
          {selectedTheme.needsLegend && <PieceLegend theme={selectedTheme} />}
        </section>
      </PopoverContent>
    </Popover>
  )
}

function ThemeSwatch({ theme }: { theme: BoardTheme }) {
  return (
    <span aria-hidden className="relative grid aspect-square w-full grid-cols-4 overflow-hidden rounded" style={theme.boardStyle}>
      {SWATCH_SQUARES.map((light, i) => (
        <span key={i} style={light ? theme.lightSquareStyle : theme.darkSquareStyle} />
      ))}
      <span className="absolute inset-[18%]">{theme.pieces.wN?.()}</span>
    </span>
  )
}

function PieceLegend({ theme }: { theme: BoardTheme }) {
  return (
    <ul aria-label={`${theme.label} piece key`} className="bg-muted grid grid-cols-6 gap-1 rounded-lg p-1.5">
      {LEGEND.map(({ key, name }) => (
        <li key={key} className="text-muted-foreground flex flex-col items-center gap-0.5 text-[0.65rem]">
          <span aria-hidden className="size-7 rounded p-0.5" style={theme.darkSquareStyle}>
            {theme.pieces[key]?.()}
          </span>
          {name}
        </li>
      ))}
    </ul>
  )
}
