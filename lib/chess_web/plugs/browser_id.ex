defmodule ChessWeb.Plugs.BrowserId do
  @moduledoc """
  Gives each browser a random id in its signed session cookie. The id is the player's
  seat in every game this browser joins, so reopening a link resumes the same side.
  """

  @behaviour Plug

  import Plug.Conn

  @impl true
  def init(opts), do: opts

  @impl true
  def call(conn, _opts) do
    case get_session(conn, "browser_id") do
      id when is_binary(id) ->
        conn

      nil ->
        put_session(
          conn,
          "browser_id",
          Base.url_encode64(:crypto.strong_rand_bytes(16), padding: false)
        )
    end
  end
end
