defmodule Chess.Rules.PerftTest do
  use ExUnit.Case, async: true

  alias Chess.Rules

  @positions [
    start: {"rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1", [20, 400, 8902, 197_281]},
    kiwipete:
      {"r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1", [48, 2039, 97862]},
    cpw_position_3: {"8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1", [14, 191, 2812, 43238]},
    cpw_position_4:
      {"r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1", [6, 264, 9467]},
    cpw_position_5:
      {"rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ - 1 8", [44, 1486, 62379]}
  ]

  for {name, {fen, counts}} <- @positions, {nodes, depth} <- Enum.with_index(counts, 1) do
    test "#{name} perft(#{depth}) = #{nodes}" do
      {:ok, game} = Rules.from_fen(unquote(fen))
      assert Rules.perft(game, unquote(depth)) == unquote(nodes)
    end
  end
end
