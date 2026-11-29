import { usePathname } from '@/lib/router'
import { GamePage } from '@/pages/game'
import { HomePage } from '@/pages/home'

const GAME_ROUTE = /^\/g\/([A-Za-z0-9]+)\/?$/

export function App() {
  const id = GAME_ROUTE.exec(usePathname())?.[1]
  return id ? <GamePage key={id} id={id} /> : <HomePage />
}
