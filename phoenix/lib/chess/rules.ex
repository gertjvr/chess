defmodule Chess.Rules do
  @moduledoc """
  Chess rules: legal moves, SAN, and game outcome, matching chess.js semantics.

  Squares are named strings ("e4") at this boundary. A `Chess.Rules.Game` is built
  by `new/0`, `replay/1`, or `from_fen/1` and advanced only through `play/2`.
  """

  alias Chess.Rules.{Game, Move, Ply, Position, San, Square}

  @type color :: :white | :black
  @type piece :: :pawn | :knight | :bishop | :rook | :queen | :king
  @type side :: :kingside | :queenside
  @type square :: String.t()
  @type draw :: :stalemate | :insufficient | :threefold | :fifty_move
  @type outcome :: :ongoing | {:checkmate, winner :: color()} | {:draw, draw()}
  @type move_input :: %{from: square(), to: square(), promotion: piece() | nil}

  @start_fen "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"

  # Elixir's inferred signatures drop the results of remote calls, so every value a caller
  # receives is built in this module and closed domains are guarded: callers then get
  # precise types from the compiler.
  defguardp is_color(color) when color in [:white, :black]

  defguardp is_piece_or_nil(piece)
            when piece in [nil, :pawn, :knight, :bishop, :rook, :queen, :king]

  @spec new() :: Game.t()
  def new do
    {:ok, position} = Position.from_fen(@start_fen)
    start(position)
  end

  @spec from_fen(String.t()) :: {:ok, Game.t()} | {:error, :invalid_fen}
  def from_fen(fen) when is_binary(fen) do
    case Position.from_fen(fen) do
      {:ok, position} -> {:ok, start(position)}
      {:error, :invalid_fen} -> {:error, :invalid_fen}
    end
  end

  @spec replay([String.t()]) :: {:ok, Game.t()} | {:error, :illegal_move}
  def replay(ucis) when is_list(ucis) do
    case Enum.reduce_while(ucis, new(), &replay_step/2) do
      %Game{} = game -> {:ok, game}
      :illegal_move -> {:error, :illegal_move}
    end
  end

  @spec play(Game.t(), move_input()) :: {:ok, Game.t(), Move.t()} | {:error, :illegal_move}
  def play(%Game{position: position} = game, %{from: from, to: to, promotion: promotion})
      when is_binary(from) and is_binary(to) and is_piece_or_nil(promotion) do
    legal = Position.legal_plies(position)

    with {:ok, from} <- Square.parse(from),
         {:ok, to} <- Square.parse(to),
         %Ply{} = ply <- Enum.find(legal, &chosen?(&1, from, to, promotion)) do
      move = to_move(position, ply, legal)
      {:ok, advance(game, Position.play(position, ply), move), move}
    else
      _illegal -> {:error, :illegal_move}
    end
  end

  @spec legal_moves(Game.t(), square()) :: [Move.t()]
  def legal_moves(%Game{position: position}, square) when is_binary(square) do
    case Square.parse(square) do
      {:ok, from} ->
        legal = Position.legal_plies(position)
        for %Ply{from: ^from} = ply <- legal, do: to_move(position, ply, legal)

      :error ->
        []
    end
  end

  @spec turn(Game.t()) :: color()
  def turn(%Game{position: %Position{turn: turn}}) when is_color(turn), do: turn

  @spec opponent(color()) :: color()
  def opponent(:white), do: :black
  def opponent(:black), do: :white

  @spec in_check?(Game.t()) :: boolean()
  def in_check?(%Game{position: position}), do: Position.in_check?(position)

  @spec outcome(Game.t()) :: outcome()
  def outcome(%Game{position: position} = game) do
    stuck = Position.legal_plies(position) == []

    cond do
      stuck and Position.in_check?(position) -> {:checkmate, opponent(position.turn)}
      stuck -> {:draw, :stalemate}
      Position.insufficient_material?(position) -> {:draw, :insufficient}
      Map.fetch!(game.repetitions, Position.repetition_key(position)) >= 3 -> {:draw, :threefold}
      position.halfmove >= 100 -> {:draw, :fifty_move}
      true -> :ongoing
    end
  end

  @spec board(Game.t()) :: %{square() => {color(), piece()}}
  def board(%Game{position: position}),
    do: Map.new(position.board, fn {square, piece} -> {Square.name(square), piece} end)

  @spec king_square(Game.t(), color()) :: square()
  def king_square(%Game{position: position}, color) when is_color(color),
    do: Square.name(Position.king(position, color))

  @spec history(Game.t()) :: [Move.t()]
  def history(%Game{moves_newest_first: moves}), do: Enum.reverse(moves)

  @spec last_move(Game.t()) :: Move.t() | nil
  def last_move(%Game{moves_newest_first: [%Move{} = move | _earlier]}), do: move
  def last_move(%Game{moves_newest_first: []}), do: nil

  @spec uci(Move.t()) :: String.t()
  def uci(%Move{from: from, to: to, promotion: nil}), do: from <> to
  def uci(%Move{from: from, to: to, promotion: piece}), do: from <> to <> Position.letter(piece)

  @spec fen(Game.t()) :: String.t()
  def fen(%Game{position: position}), do: Position.to_fen(position)

  @spec perft(Game.t(), non_neg_integer()) :: non_neg_integer()
  def perft(%Game{position: position}, depth), do: Position.perft(position, depth)

  defp start(%Position{} = position) do
    %Game{
      position: position,
      moves_newest_first: [],
      repetitions: %{Position.repetition_key(position) => 1}
    }
  end

  defp advance(%Game{} = game, %Position{} = position, %Move{} = move) do
    %Game{
      position: position,
      moves_newest_first: [move | game.moves_newest_first],
      repetitions: Map.update(game.repetitions, Position.repetition_key(position), 1, &(&1 + 1))
    }
  end

  defp replay_step(uci, %Game{} = game) do
    with {:ok, input} <- parse_uci(uci),
         {:ok, game, _move} <- play(game, input) do
      {:cont, game}
    else
      _illegal -> {:halt, :illegal_move}
    end
  end

  defp chosen?(%Ply{from: from, to: to, promotion: nil}, from, to, _promotion), do: true
  defp chosen?(%Ply{from: from, to: to, promotion: promotion}, from, to, promotion), do: true
  defp chosen?(%Ply{}, _from, _to, _promotion), do: false

  defp parse_uci(<<from::binary-size(2), to::binary-size(2)>>),
    do: {:ok, %{from: from, to: to, promotion: nil}}

  defp parse_uci(<<from::binary-size(2), to::binary-size(2), letter::binary-size(1)>>) do
    with {:ok, piece} <- Position.piece_of_letter(letter),
         do: {:ok, %{from: from, to: to, promotion: piece}}
  end

  defp parse_uci(_uci), do: :error

  defp to_move(%Position{turn: color} = position, %Ply{} = ply, legal) do
    %Move{
      from: Square.name(ply.from),
      to: Square.name(ply.to),
      color: color,
      piece: ply.piece,
      captured: ply.captured,
      promotion: ply.promotion,
      castle: ply.castle,
      en_passant: ply.en_passant,
      san: San.notate(position, ply, legal)
    }
  end
end
