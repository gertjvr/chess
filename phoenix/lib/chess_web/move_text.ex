defmodule ChessWeb.MoveText do
  @moduledoc "Plain-English move descriptions and piece glyphs for the move list."

  alias Chess.Rules.Move

  @spec glyph(Chess.Rules.color(), Chess.Rules.piece()) :: String.t()
  def glyph(:white, :king), do: "♔"
  def glyph(:white, :queen), do: "♕"
  def glyph(:white, :rook), do: "♖"
  def glyph(:white, :bishop), do: "♗"
  def glyph(:white, :knight), do: "♘"
  def glyph(:white, :pawn), do: "♙"
  def glyph(:black, :king), do: "♚"
  def glyph(:black, :queen), do: "♛"
  def glyph(:black, :rook), do: "♜"
  def glyph(:black, :bishop), do: "♝"
  def glyph(:black, :knight), do: "♞"
  def glyph(:black, :pawn), do: "♟"

  @spec describe(Move.t()) :: String.t()
  def describe(%Move{castle: :kingside} = move), do: "Castled kingside" <> outcome(move)
  def describe(%Move{castle: :queenside} = move), do: "Castled queenside" <> outcome(move)

  def describe(%Move{} = move) do
    action =
      if move.captured, do: "takes #{name(move.captured)} on #{move.to}", else: "to #{move.to}"

    en_passant = if move.en_passant, do: " (en passant)", else: ""
    promotion = if move.promotion, do: ", becomes #{name(move.promotion)}", else: ""

    String.capitalize(name(move.piece)) <>
      " #{move.from} #{action}#{en_passant}#{promotion}" <> outcome(move)
  end

  @spec name(Chess.Rules.piece()) :: String.t()
  def name(:pawn), do: "pawn"
  def name(:knight), do: "knight"
  def name(:bishop), do: "bishop"
  def name(:rook), do: "rook"
  def name(:queen), do: "queen"
  def name(:king), do: "king"

  defp outcome(%Move{san: san}) do
    cond do
      String.ends_with?(san, "#") -> ", checkmate"
      String.ends_with?(san, "+") -> ", check"
      true -> ""
    end
  end
end
