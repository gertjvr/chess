defmodule Chess.Rules.Position do
  @moduledoc false

  alias Chess.Rules
  alias Chess.Rules.{Ply, Square}

  @enforce_keys [:board, :turn, :castling, :en_passant, :halfmove, :fullmove, :kings]
  defstruct @enforce_keys

  @type castling_right :: {Rules.color(), Rules.side()}
  @type board :: %{Square.t() => {Rules.color(), Rules.piece()}}
  @type t :: %__MODULE__{
          board: board(),
          turn: Rules.color(),
          castling: [castling_right()],
          en_passant: Square.t() | nil,
          halfmove: non_neg_integer(),
          fullmove: pos_integer(),
          kings: %{Rules.color() => Square.t()}
        }
  @type repetition_key :: {board(), Rules.color(), [castling_right()], Square.t() | nil}

  @knight_jumps [{1, 2}, {2, 1}, {2, -1}, {1, -2}, {-1, -2}, {-2, -1}, {-2, 1}, {-1, 2}]
  @king_steps [{1, 0}, {1, 1}, {0, 1}, {-1, 1}, {-1, 0}, {-1, -1}, {0, -1}, {1, -1}]
  @straight [{1, 0}, {-1, 0}, {0, 1}, {0, -1}]
  @diagonal [{1, 1}, {1, -1}, {-1, 1}, {-1, -1}]
  @promotions [:queen, :rook, :bishop, :knight]
  @rights [{:white, :kingside}, {:white, :queenside}, {:black, :kingside}, {:black, :queenside}]

  @spec letter(Rules.piece()) :: String.t()
  @spec piece_of_letter(String.t()) :: {:ok, Rules.piece()} | :error
  for {piece, letter} <- [pawn: "p", knight: "n", bishop: "b", rook: "r", queen: "q", king: "k"] do
    def letter(unquote(piece)), do: unquote(letter)
    def piece_of_letter(unquote(letter)), do: {:ok, unquote(piece)}
  end

  def piece_of_letter(_letter), do: :error

  for {right, letter} <- Enum.zip(@rights, ["K", "Q", "k", "q"]) do
    defp right_letter(unquote(right)), do: unquote(letter)
  end

  defp forward(:white), do: 1
  defp forward(:black), do: -1

  defp home_rank(:white), do: 0
  defp home_rank(:black), do: 7

  defp pawn_rank(:white), do: 1
  defp pawn_rank(:black), do: 6

  defp en_passant_rank(:white), do: 5
  defp en_passant_rank(:black), do: 2

  defp castle_path(:kingside), do: %{king_to: 6, rook_from: 7, rook_to: 5, between: [5, 6]}
  defp castle_path(:queenside), do: %{king_to: 2, rook_from: 0, rook_to: 3, between: [1, 2, 3]}

  @spec king(t(), Rules.color()) :: Square.t()
  def king(%__MODULE__{kings: kings}, color), do: Map.fetch!(kings, color)

  @spec in_check?(t()) :: boolean()
  def in_check?(%__MODULE__{turn: us} = position),
    do: attacked?(position.board, king(position, us), Rules.opponent(us))

  @spec legal_plies(t()) :: [Ply.t()]
  def legal_plies(%__MODULE__{board: board, turn: us} = position) do
    for {from, {^us, piece}} <- board,
        ply <- piece_plies(position, from, piece),
        legal?(position, ply),
        do: ply
  end

  @spec play(t(), Ply.t()) :: t()
  def play(%__MODULE__{turn: us} = position, %Ply{} = ply) do
    %__MODULE__{
      board: move_pieces(position.board, us, ply),
      turn: Rules.opponent(us),
      castling: Enum.reject(position.castling, &touched?(&1, ply)),
      en_passant: en_passant_target(ply),
      halfmove: if(ply.piece == :pawn or ply.captured != nil, do: 0, else: position.halfmove + 1),
      fullmove: if(us == :black, do: position.fullmove + 1, else: position.fullmove),
      kings: if(ply.piece == :king, do: %{position.kings | us => ply.to}, else: position.kings)
    }
  end

  @spec perft(t(), non_neg_integer()) :: non_neg_integer()
  def perft(%__MODULE__{}, 0), do: 1
  def perft(%__MODULE__{} = position, 1), do: length(legal_plies(position))

  def perft(%__MODULE__{} = position, depth) do
    position
    |> legal_plies()
    |> Enum.reduce(0, fn ply, nodes -> nodes + perft(play(position, ply), depth - 1) end)
  end

  @spec insufficient_material?(t()) :: boolean()
  def insufficient_material?(%__MODULE__{board: board}) do
    minors =
      for {{file, rank}, {_color, piece}} <- board,
          piece != :king,
          do: {piece, rem(file + rank, 2)}

    case minors do
      [] -> true
      [{:knight, _shade}] -> true
      _ -> match?([{:bishop, _shade}], Enum.uniq(minors))
    end
  end

  @spec repetition_key(t()) :: repetition_key()
  def repetition_key(%__MODULE__{} = position),
    do: {position.board, position.turn, position.castling, legal_en_passant(position)}

  defp legal_en_passant(%__MODULE__{en_passant: nil}), do: nil

  defp legal_en_passant(%__MODULE__{} = position) do
    if Enum.any?(legal_plies(position), & &1.en_passant), do: position.en_passant
  end

  defp piece_plies(position, from, :pawn), do: pawn_plies(position, from)
  defp piece_plies(position, from, :knight), do: leaps(position, from, :knight, @knight_jumps)
  defp piece_plies(position, from, :bishop), do: slides(position, from, :bishop, @diagonal)
  defp piece_plies(position, from, :rook), do: slides(position, from, :rook, @straight)

  defp piece_plies(position, from, :queen),
    do: slides(position, from, :queen, @straight ++ @diagonal)

  defp piece_plies(position, from, :king),
    do: leaps(position, from, :king, @king_steps) ++ castles(position)

  defp leaps(%__MODULE__{board: board, turn: us}, from, piece, offsets) do
    for offset <- offsets,
        to <- Square.shift(from, offset),
        ply <- land(board, us, from, to, piece),
        do: ply
  end

  defp slides(%__MODULE__{board: board, turn: us}, from, piece, directions) do
    for direction <- directions,
        to <- ray(board, from, direction),
        ply <- land(board, us, from, to, piece),
        do: ply
  end

  defp ray(board, square, direction) do
    case Square.shift(square, direction) do
      [next] when is_map_key(board, next) -> [next]
      [next] -> [next | ray(board, next, direction)]
      [] -> []
    end
  end

  defp land(board, us, from, to, piece) do
    case board do
      %{^to => {^us, _piece}} -> []
      %{^to => {_them, captured}} -> [%Ply{from: from, to: to, piece: piece, captured: captured}]
      %{} -> [%Ply{from: from, to: to, piece: piece}]
    end
  end

  defp pawn_plies(%__MODULE__{board: board, turn: us} = position, {file, rank} = from) do
    one = {file, rank + forward(us)}
    two = {file, rank + 2 * forward(us)}

    pushes =
      cond do
        is_map_key(board, one) -> []
        rank == pawn_rank(us) and not is_map_key(board, two) -> [one, two]
        true -> [one]
      end

    captures =
      for side <- [-1, 1],
          to <- Square.shift(from, {side, forward(us)}),
          ply <- pawn_capture(position, from, to),
          do: ply

    pushes
    |> Enum.map(&%Ply{from: from, to: &1, piece: :pawn})
    |> Enum.concat(captures)
    |> Enum.flat_map(&promote/1)
  end

  defp pawn_capture(%__MODULE__{board: board, turn: us, en_passant: en_passant}, from, to) do
    case board do
      %{^to => {^us, _piece}} ->
        []

      %{^to => {_them, captured}} ->
        [%Ply{from: from, to: to, piece: :pawn, captured: captured}]

      %{} when to == en_passant ->
        [%Ply{from: from, to: to, piece: :pawn, captured: :pawn, en_passant: true}]

      %{} ->
        []
    end
  end

  defp promote(%Ply{to: {_file, rank}} = ply) when rank in [0, 7],
    do: for(piece <- @promotions, do: %Ply{ply | promotion: piece})

  defp promote(%Ply{} = ply), do: [ply]

  defp castles(%__MODULE__{board: board, turn: us, castling: castling}) do
    for {^us, side} <- castling, ply <- castle(board, us, side), do: ply
  end

  defp castle(board, us, side) do
    rank = home_rank(us)
    %{king_to: king_to, rook_to: rook_to, between: between} = castle_path(side)

    if Enum.all?(between, &(not is_map_key(board, {&1, rank}))) and
         Enum.all?([4, rook_to, king_to], &(not attacked?(board, {&1, rank}, Rules.opponent(us)))) do
      [%Ply{from: {4, rank}, to: {king_to, rank}, piece: :king, castle: side}]
    else
      []
    end
  end

  defp legal?(%__MODULE__{board: board, turn: us} = position, %Ply{} = ply) do
    king = if ply.piece == :king, do: ply.to, else: king(position, us)
    not attacked?(move_pieces(board, us, ply), king, Rules.opponent(us))
  end

  defp move_pieces(board, us, %Ply{from: from, to: to} = ply) do
    board
    |> Map.delete(from)
    |> Map.put(to, {us, ply.promotion || ply.piece})
    |> remove_en_passant_victim(ply)
    |> move_castled_rook(us, ply)
  end

  defp remove_en_passant_victim(board, %Ply{
         en_passant: true,
         from: {_file, rank},
         to: {file, _rank}
       }),
       do: Map.delete(board, {file, rank})

  defp remove_en_passant_victim(board, %Ply{}), do: board

  defp move_castled_rook(board, _us, %Ply{castle: nil}), do: board

  defp move_castled_rook(board, us, %Ply{castle: side, to: {_file, rank}}) do
    %{rook_from: rook_from, rook_to: rook_to} = castle_path(side)
    board |> Map.delete({rook_from, rank}) |> Map.put({rook_to, rank}, {us, :rook})
  end

  defp touched?({color, side}, %Ply{from: from, to: to}) do
    rank = home_rank(color)
    Enum.any?([{4, rank}, {castle_path(side).rook_from, rank}], &(&1 in [from, to]))
  end

  defp en_passant_target(%Ply{piece: :pawn, from: {file, from_rank}, to: {file, to_rank}})
       when abs(from_rank - to_rank) == 2,
       do: {file, div(from_rank + to_rank, 2)}

  defp en_passant_target(%Ply{}), do: nil

  @spec attacked?(board(), Square.t(), Rules.color()) :: boolean()
  def attacked?(board, square, by) do
    piece_on_any?(board, square, @knight_jumps, {by, :knight}) or
      piece_on_any?(board, square, @king_steps, {by, :king}) or
      piece_on_any?(board, square, [{-1, -forward(by)}, {1, -forward(by)}], {by, :pawn}) or
      Enum.any?(@straight, &ray_attack?(board, square, &1, [{by, :rook}, {by, :queen}])) or
      Enum.any?(@diagonal, &ray_attack?(board, square, &1, [{by, :bishop}, {by, :queen}]))
  end

  defp piece_on_any?(board, {file, rank}, offsets, piece),
    do: Enum.any?(offsets, fn {df, dr} -> Map.get(board, {file + df, rank + dr}) == piece end)

  defp ray_attack?(board, square, direction, attackers) do
    case Square.shift(square, direction) do
      [next] when is_map_key(board, next) -> Map.fetch!(board, next) in attackers
      [next] -> ray_attack?(board, next, direction, attackers)
      [] -> false
    end
  end

  @spec from_fen(String.t()) :: {:ok, t()} | {:error, :invalid_fen}
  def from_fen(fen) do
    with [placement, turn, castling, en_passant, halfmove, fullmove] <- String.split(fen, " "),
         {:ok, board} <- parse_ranks(String.split(placement, "/"), 7, %{}),
         {:ok, kings} <- find_kings(board),
         {:ok, turn} <- parse_turn(turn),
         {:ok, castling} <- parse_castling(castling, board),
         {:ok, en_passant} <- parse_en_passant(en_passant, board, turn),
         {halfmove, ""} when halfmove >= 0 <- Integer.parse(halfmove),
         {fullmove, ""} when fullmove >= 1 <- Integer.parse(fullmove) do
      {:ok,
       %__MODULE__{
         board: board,
         turn: turn,
         castling: castling,
         en_passant: en_passant,
         halfmove: halfmove,
         fullmove: fullmove,
         kings: kings
       }}
    else
      _invalid -> {:error, :invalid_fen}
    end
  end

  defp parse_ranks([], -1, board), do: {:ok, board}

  defp parse_ranks([row | rows], rank, board) when rank >= 0 do
    with {:ok, board} <- parse_row(row, {0, rank}, board), do: parse_ranks(rows, rank - 1, board)
  end

  defp parse_ranks(_rows, _rank, _board), do: :error

  defp parse_row(<<>>, {8, _rank}, board), do: {:ok, board}

  defp parse_row(<<digit, rest::binary>>, {file, rank}, board) when digit in ?1..?8,
    do: parse_row(rest, {file + digit - ?0, rank}, board)

  defp parse_row(<<letter::binary-size(1), rest::binary>>, {file, rank} = square, board)
       when file < 8 do
    case piece_of_letter(String.downcase(letter)) do
      {:ok, :pawn} when rank in [0, 7] ->
        :error

      {:ok, piece} ->
        parse_row(rest, {file + 1, rank}, Map.put(board, square, {letter_color(letter), piece}))

      :error ->
        :error
    end
  end

  defp parse_row(_row, _square, _board), do: :error

  defp letter_color(letter), do: if(letter == String.downcase(letter), do: :black, else: :white)

  defp find_kings(board) do
    case Enum.sort(for {square, {color, :king}} <- board, do: {color, square}) do
      [{:black, black}, {:white, white}] -> {:ok, %{white: white, black: black}}
      _kings -> :error
    end
  end

  defp parse_turn("w"), do: {:ok, :white}
  defp parse_turn("b"), do: {:ok, :black}
  defp parse_turn(_turn), do: :error

  defp parse_castling("-", _board), do: {:ok, []}

  defp parse_castling(field, board) do
    rights = for right <- @rights, String.contains?(field, right_letter(right)), do: right

    if Enum.map_join(rights, &right_letter/1) == field,
      do: {:ok, Enum.filter(rights, &castling_pieces_home?(board, &1))},
      else: :error
  end

  defp castling_pieces_home?(board, {color, side}) do
    rank = home_rank(color)

    Map.get(board, {4, rank}) == {color, :king} and
      Map.get(board, {castle_path(side).rook_from, rank}) == {color, :rook}
  end

  defp parse_en_passant("-", _board, _turn), do: {:ok, nil}

  defp parse_en_passant(field, board, turn) do
    them = Rules.opponent(turn)

    case Square.parse(field) do
      {:ok, {file, rank} = target} ->
        cond do
          rank != en_passant_rank(turn) -> :error
          Map.get(board, {file, rank - forward(them)}) == {them, :pawn} -> {:ok, target}
          true -> {:ok, nil}
        end

      :error ->
        :error
    end
  end

  @spec to_fen(t()) :: String.t()
  def to_fen(%__MODULE__{} = position) do
    Enum.join(
      [
        Enum.map_join(7..0//-1, "/", &fen_row(position.board, &1)),
        if(position.turn == :white, do: "w", else: "b"),
        castling_field(position.castling),
        en_passant_field(legal_en_passant(position)),
        Integer.to_string(position.halfmove),
        Integer.to_string(position.fullmove)
      ],
      " "
    )
  end

  defp fen_row(board, rank) do
    {row, gap} =
      Enum.reduce(0..7, {"", 0}, fn file, {row, gap} ->
        case Map.get(board, {file, rank}) do
          nil -> {row, gap + 1}
          piece -> {row <> gap_field(gap) <> fen_letter(piece), 0}
        end
      end)

    row <> gap_field(gap)
  end

  defp gap_field(0), do: ""
  defp gap_field(gap), do: Integer.to_string(gap)

  defp fen_letter({:white, piece}), do: String.upcase(letter(piece))
  defp fen_letter({:black, piece}), do: letter(piece)

  defp castling_field([]), do: "-"
  defp castling_field(rights), do: Enum.map_join(rights, &right_letter/1)

  defp en_passant_field(nil), do: "-"
  defp en_passant_field(square), do: Square.name(square)
end
