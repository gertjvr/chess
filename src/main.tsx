import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import { App } from '@/App'
import { TooltipProvider } from '@/components/ui/tooltip'
import { syncColorMode } from '@/lib/color-mode'
import './index.css'

syncColorMode()

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <TooltipProvider>
      <App />
    </TooltipProvider>
  </StrictMode>,
)
