import { useCallback, useEffect, useReducer, useRef, useState } from 'react'
import type { MoveInput } from '@/shared/game'
import type { ClientMsg, ErrorCode, PublicGameView, ServerMsg } from '@/shared/protocol'

export type Connection = 'connecting' | 'open' | 'reconnecting' | 'missing'

const MAX_BACKOFF_MS = 15_000

export type SessionState = {
  view: PublicGameView | null
  error: ErrorCode | null
  // Our move as shown before the server answers. The next answer that changes the position or reports an error replaces it.
  pending: { basePgn: string; fen: string } | null
}

export type SessionEvent = { type: 'received'; msg: ServerMsg } | { type: 'moved'; fen: string }

export const initialSession: SessionState = { view: null, error: null, pending: null }

export function reduceSession(state: SessionState, event: SessionEvent): SessionState {
  if (event.type === 'moved') return state.view ? { ...state, pending: { basePgn: state.view.pgn, fen: event.fen } } : state
  const { msg } = event
  if (msg.type === 'error') return { ...state, error: msg.code, pending: null }
  const pending = state.pending?.basePgn === msg.view.pgn ? state.pending : null
  return { view: msg.view, error: null, pending }
}

export function useGame(id: string, token: string) {
  const [session, dispatch] = useReducer(reduceSession, initialSession)
  const [connection, setConnection] = useState<Connection>('connecting')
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
      ws.onmessage = (event) => dispatch({ type: 'received', msg: JSON.parse(String(event.data)) as ServerMsg })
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

  const move = useCallback(
    (input: MoveInput, previewFen: string) => {
      if (send({ type: 'move', ...input })) dispatch({ type: 'moved', fen: previewFen })
    },
    [send],
  )

  return { ...session, connection, send, move }
}
