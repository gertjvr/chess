import "phoenix_html"
import {Socket} from "phoenix"
import {LiveSocket} from "phoenix_live_view"

const csrfToken = document.querySelector("meta[name='csrf-token']").getAttribute("content")
const liveSocket = new LiveSocket("/live", Socket, {params: {_csrf_token: csrfToken}})

window.addEventListener("chess:copy", (event) => navigator.clipboard.writeText(event.target.dataset.copy))

liveSocket.connect()
window.liveSocket = liveSocket
