import { useCallback, useEffect, useRef, useState } from 'react'
import type { ClientMsg, ErrorCode, PublicGameView, ServerMsg } from '@/shared/protocol'

export type Connection = 'connecting' | 'open' | 'reconnecting' | 'missing'

const MAX_BACKOFF_MS = 15_000

export function useGame(id: string, token: string) {
  const [view, setView] = useState<PublicGameView | null>(null)
  const [connection, setConnection] = useState<Connection>('connecting')
  const [error, setError] = useState<ErrorCode | null>(null)
  const [errorSeq, setErrorSeq] = useState(0)
  const socket = useRef<WebSocket | null>(null)

  useEffect(() => {
    let disposed = false
    let attempt = 0
    let retry: ReturnType<typeof setTimeout> | undefined

    const open = () => {
      const ws = new WebSocket(`${location.origin.replace(/^http/, 'ws')}/api/games/${id}/ws`)
      socket.current = ws
      ws.onopen = () => {
        attempt = 0
        setConnection('open')
        ws.send(JSON.stringify({ type: 'join', token } satisfies ClientMsg))
      }
      ws.onmessage = (event) => {
        const msg = JSON.parse(String(event.data)) as ServerMsg
        if (msg.type === 'state') {
          setView(msg.view)
          setError(null)
        } else {
          setError(msg.code)
          setErrorSeq((n) => n + 1)
        }
      }
      ws.onclose = async (event) => {
        if (disposed) return
        // A WebSocket never exposes the HTTP status of a failed upgrade, so ask plainly.
        const gone = event.code === 1001 || (await fetch(`/api/games/${id}/ws`).then((r) => r.status === 404, () => false))
        if (disposed) return
        if (gone) return setConnection('missing')
        setConnection('reconnecting')
        const delay = Math.min(MAX_BACKOFF_MS, 500 * 2 ** attempt++)
        retry = setTimeout(open, delay / 2 + Math.random() * (delay / 2))
      }
    }

    open()
    return () => {
      disposed = true
      clearTimeout(retry)
      socket.current?.close()
    }
  }, [id, token])

  const send = useCallback((msg: ClientMsg): boolean => {
    const ws = socket.current
    if (ws?.readyState !== WebSocket.OPEN) return false
    ws.send(JSON.stringify(msg))
    return true
  }, [])

  return { view, connection, error, errorSeq, send }
}
