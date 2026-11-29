defmodule ChessWeb.Themes do
  @moduledoc """
  The four board themes as server-rendered data: inline CSS strings for the
  board, squares and notation, plus a complete SVG document per piece.
  """

  alias ChessWeb.Themes.{Caveman, Classic, Futuristic, Medieval, Theme}

  @type id :: :classic | :futuristic | :caveman | :medieval
  @type color :: :white | :black
  @type piece :: :pawn | :knight | :bishop | :rook | :queen | :king

  @spec ids() :: [id]
  def ids, do: [:classic, :futuristic, :caveman, :medieval]

  @spec get(id) :: Theme.t()
  def get(:classic), do: Classic.theme()
  def get(:futuristic), do: Futuristic.theme()
  def get(:caveman), do: Caveman.theme()
  def get(:medieval), do: Medieval.theme()

  defguardp is_piece(color, piece)
            when color in [:white, :black] and
                   piece in [:pawn, :knight, :bishop, :rook, :queen, :king]

  @spec piece_svg(id, color, piece) :: String.t()
  def piece_svg(:classic, color, piece) when is_piece(color, piece),
    do: Classic.piece_svg(color, piece)

  def piece_svg(:futuristic, color, piece) when is_piece(color, piece),
    do: Futuristic.piece_svg(color, piece)

  def piece_svg(:caveman, color, piece) when is_piece(color, piece),
    do: Caveman.piece_svg(color, piece)

  def piece_svg(:medieval, color, piece) when is_piece(color, piece),
    do: Medieval.piece_svg(color, piece)
end
