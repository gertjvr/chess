defmodule Chess.Games.Match do
  @moduledoc """
  The rules of a two-player match over a `Chess.Games.Game` record: who sits where,
  whose turn it is, and how the game ends. Pure functions; the Ash actions call them.
  """

  alias Chess.Games.Game
  alias Chess.Rules

  @type color :: Rules.color()
  @type seat :: color | :spectator
  @type reason :: :checkmate | :stalemate | :threefold | :insufficient | :fifty_move | :resign
  @type result :: {:winner, color} | :draw
  @type status :: :waiting | :active | {:over, result, reason}

  @type play_error :: :not_a_player | :not_started | :game_over
  @type move_error :: play_error | :not_your_turn | :illegal_move
  @type rematch_error :: :not_a_player | :not_finished
  @type error :: move_error | rematch_error

  @type move_input :: %{from: Rules.square(), to: Rules.square(), promotion: Rules.piece() | nil}

  @spec opponent(color) :: color
  def opponent(:white), do: :black
  def opponent(:black), do: :white

  @spec seat_of(Game.t(), String.t()) :: seat
  def seat_of(%Game{white: player}, player) when is_binary(player), do: :white
  def seat_of(%Game{black: player}, player) when is_binary(player), do: :black
  def seat_of(%Game{}, _player), do: :spectator

  @spec position(Game.t()) :: Rules.Game.t()
  def position(%Game{moves: moves}) do
    {:ok, position} = Rules.replay(moves)
    position
  end

  @spec status(Game.t(), Rules.Game.t()) :: status
  def status(%Game{resigned: resigned}, _position) when resigned in [:white, :black],
    do: {:over, {:winner, opponent(resigned)}, :resign}

  def status(%Game{} = game, position) do
    case Rules.outcome(position) do
      {:checkmate, winner} -> {:over, {:winner, winner}, :checkmate}
      {:draw, reason} -> {:over, :draw, reason}
      :ongoing when is_binary(game.white) and is_binary(game.black) -> :active
      :ongoing -> :waiting
    end
  end

  @spec seat_open_for(Game.t(), String.t()) :: {:ok, color} | :none
  def seat_open_for(%Game{} = game, player) do
    cond do
      seat_of(game, player) != :spectator -> :none
      is_nil(game.white) -> {:ok, :white}
      is_nil(game.black) -> {:ok, :black}
      true -> :none
    end
  end

  @spec move(Game.t(), String.t(), move_input) :: {:ok, [String.t()]} | {:error, move_error}
  def move(%Game{} = game, player, input) do
    position = position(game)

    with {:ok, color} <- playable(game, position, player),
         :ok <- on_turn(position, color),
         {:ok, _next, played} <- Rules.play(position, input) do
      {:ok, game.moves ++ [Rules.uci(played)]}
    end
  end

  @spec resign(Game.t(), String.t()) :: {:ok, color} | {:error, play_error}
  def resign(%Game{} = game, player), do: playable(game, position(game), player)

  @spec plan_rematch(Game.t(), String.t()) ::
          {:ok, %{by: color, white: String.t(), black: String.t()}} | {:error, rematch_error}
  def plan_rematch(%Game{} = game, player) do
    case {seat_of(game, player), status(game, position(game))} do
      {:spectator, _} -> {:error, :not_a_player}
      {by, {:over, _, _}} -> {:ok, %{by: by, white: game.black, black: game.white}}
      {_, _} -> {:error, :not_finished}
    end
  end

  defp playable(game, position, player) do
    case {seat_of(game, player), status(game, position)} do
      {:spectator, _} -> {:error, :not_a_player}
      {_, :waiting} -> {:error, :not_started}
      {_, {:over, _, _}} -> {:error, :game_over}
      {color, :active} -> {:ok, color}
    end
  end

  defp on_turn(position, color) do
    if Rules.turn(position) == color, do: :ok, else: {:error, :not_your_turn}
  end
end
