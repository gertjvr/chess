import { useState } from 'react'
import { Loader2 } from 'lucide-react'
import { AppearanceMenu } from '@/components/appearance-menu'
import { Button } from '@/components/ui/button'
import { Card, CardContent, CardDescription, CardFooter, CardHeader, CardTitle } from '@/components/ui/card'
import { navigate } from '@/lib/router'
import { saveToken } from '@/lib/token'
import { cn } from '@/lib/utils'
import type { CreateGameBody } from '@/shared/protocol'

type ColorChoice = CreateGameBody['color']

const CHOICES: Array<{ value: ColorChoice; label: string; glyph: string }> = [
  { value: 'w', label: 'White', glyph: '♔' },
  { value: 'random', label: 'Random', glyph: '?' },
  { value: 'b', label: 'Black', glyph: '♚' },
]

export function HomePage() {
  const [color, setColor] = useState<ColorChoice>('random')
  const [creating, setCreating] = useState(false)
  const [failed, setFailed] = useState(false)

  async function create() {
    setCreating(true)
    setFailed(false)
    const token = crypto.randomUUID()
    try {
      const response = await fetch('/api/games', {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({ color, token } satisfies CreateGameBody),
      })
      if (!response.ok) throw new Error(String(response.status))
      const { id } = (await response.json()) as { id: string }
      saveToken(id, token)
      navigate(`/g/${id}`)
    } catch {
      setFailed(true)
      setCreating(false)
    }
  }

  return (
    <div className="relative mx-auto max-w-6xl px-4">
      <header className="absolute inset-x-4 top-0 flex h-14 items-center justify-end">
        <AppearanceMenu />
      </header>
      <main className="mx-auto flex min-h-svh max-w-md flex-col justify-center gap-6 py-14">
        <div className="text-center">
          <div className="text-6xl leading-none">♞</div>
          <h1 className="mt-3 text-2xl font-semibold tracking-tight">Chess</h1>
          <p className="text-muted-foreground mt-1 text-sm">Start a game and send the link to a friend.</p>
        </div>
        <Card>
          <CardHeader>
            <CardTitle>New game</CardTitle>
            <CardDescription>Pick the side you want to play.</CardDescription>
          </CardHeader>
          <CardContent>
            <div role="radiogroup" aria-label="Your color" className="grid grid-cols-3 gap-2">
              {CHOICES.map((choice) => (
                <button
                  key={choice.value}
                  type="button"
                  role="radio"
                  aria-checked={color === choice.value}
                  onClick={() => setColor(choice.value)}
                  className={cn(
                    'flex flex-col items-center gap-1 rounded-lg border py-3 text-sm transition-colors',
                    'focus-visible:ring-ring/50 outline-none focus-visible:ring-3',
                    color === choice.value ? 'border-primary bg-primary/5 font-medium' : 'hover:bg-muted',
                  )}
                >
                  <span className="text-3xl leading-none">{choice.glyph}</span>
                  {choice.label}
                </button>
              ))}
            </div>
          </CardContent>
          <CardFooter className="flex-col items-stretch gap-2">
            <Button size="lg" onClick={create} disabled={creating}>
              {creating && <Loader2 className="animate-spin" />}
              Create game
            </Button>
            {failed && <p className="text-destructive text-center text-sm">Could not create a game. Try again.</p>}
          </CardFooter>
        </Card>
      </main>
    </div>
  )
}
