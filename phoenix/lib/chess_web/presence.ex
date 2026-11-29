defmodule ChessWeb.Presence do
  @moduledoc "Tracks which seats have a live page open, so the opponent badge reads Online or Offline."

  use Phoenix.Presence, otp_app: :chess, pubsub_server: Chess.PubSub

  @spec topic(String.t()) :: String.t()
  def topic(game_id), do: "presence:" <> game_id

  @spec connected(String.t()) :: %{white: boolean, black: boolean}
  def connected(game_id) do
    seats = for {_key, %{metas: metas}} <- list(topic(game_id)), %{seat: seat} <- metas, do: seat
    %{white: :white in seats, black: :black in seats}
  end
end
