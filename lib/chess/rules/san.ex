defmodule Chess.Rules.San do
  @moduledoc false

  alias Chess.Rules.{Ply, Position, Square}

  @spec notate(Position.t(), Ply.t(), [Ply.t()]) :: String.t()
  def notate(%Position{} = position, %Ply{} = ply, legal) do
    body(ply, legal) <> suffix(Position.play(position, ply))
  end

  defp body(%Ply{castle: :kingside}, _legal), do: "O-O"
  defp body(%Ply{castle: :queenside}, _legal), do: "O-O-O"

  defp body(%Ply{piece: :pawn, from: from} = ply, _legal) do
    <<file, _rank>> = Square.name(from)
    capture(ply, <<file>>) <> Square.name(ply.to) <> promotion(ply.promotion)
  end

  defp body(%Ply{piece: piece} = ply, legal) do
    String.upcase(Position.letter(piece)) <>
      disambiguator(ply, legal) <> capture(ply, "") <> Square.name(ply.to)
  end

  defp capture(%Ply{captured: nil}, _prefix), do: ""
  defp capture(%Ply{}, prefix), do: prefix <> "x"

  defp promotion(nil), do: ""
  defp promotion(piece), do: "=" <> String.upcase(Position.letter(piece))

  defp disambiguator(%Ply{from: {file, rank} = from, to: to, piece: piece}, legal) do
    rivals = for %Ply{from: other, to: ^to, piece: ^piece} <- legal, other != from, do: other
    shares_file = Enum.any?(rivals, &match?({^file, _rank}, &1))
    shares_rank = Enum.any?(rivals, &match?({_file, ^rank}, &1))
    <<file_name, rank_name>> = Square.name(from)

    cond do
      rivals == [] -> ""
      shares_file and shares_rank -> <<file_name, rank_name>>
      shares_file -> <<rank_name>>
      true -> <<file_name>>
    end
  end

  defp suffix(%Position{} = after_move) do
    cond do
      not Position.in_check?(after_move) -> ""
      Position.legal_plies(after_move) == [] -> "#"
      true -> "+"
    end
  end
end
