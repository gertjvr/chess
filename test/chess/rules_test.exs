defmodule Chess.RulesTest do
  use ExUnit.Case, async: true

  alias Chess.Rules
  alias Chess.Rules.Move

  @start_fen "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
  @fools_mate ~w(f2f3 e7e5 g2g4 d8h4)
  @knight_shuffle ~w(g1f3 g8f6 f3g1 f6g8)

  defp replay!(ucis) do
    {:ok, game} = Rules.replay(ucis)
    game
  end

  defp fen!(fen) do
    {:ok, game} = Rules.from_fen(fen)
    game
  end

  defp play!(game, from, to, promotion \\ nil) do
    {:ok, game, move} = Rules.play(game, %{from: from, to: to, promotion: promotion})
    {game, move}
  end

  defp sans(game, square),
    do: game |> Rules.legal_moves(square) |> Enum.map(& &1.san) |> Enum.sort()

  describe "a new game" do
    test "starts from the standard position with white to move and no history" do
      game = Rules.new()
      assert Rules.fen(game) == @start_fen
      assert Rules.turn(game) == :white
      assert Rules.history(game) == []
      assert Rules.last_move(game) == nil
      assert Rules.outcome(game) == :ongoing
      refute Rules.in_check?(game)
      assert Rules.king_square(game, :white) == "e1"
      assert Rules.king_square(game, :black) == "e8"
      assert map_size(Rules.board(game)) == 32
      assert Rules.board(game)["d8"] == {:black, :queen}
      assert Rules.replay([]) == {:ok, game}
    end

    test "lists a pawn's single and double push and a knight's two jumps" do
      assert sans(Rules.new(), "e2") == ["e3", "e4"]
      assert sans(Rules.new(), "g1") == ["Nf3", "Nh3"]
    end

    test "lists nothing for an empty square, an opponent's piece, or a non-square" do
      assert Rules.legal_moves(Rules.new(), "e4") == []
      assert Rules.legal_moves(Rules.new(), "e7") == []
      assert Rules.legal_moves(Rules.new(), "z9") == []
    end
  end

  describe "play/2" do
    test "returns the played move and advances the game" do
      {game, move} = play!(Rules.new(), "e2", "e4")

      assert move == %Move{from: "e2", to: "e4", color: :white, piece: :pawn, san: "e4"}
      assert Rules.turn(game) == :black
      assert Rules.history(game) == [move]
      assert Rules.last_move(game) == move
      assert Rules.uci(move) == "e2e4"
    end

    test "rejects an illegal move" do
      assert Rules.play(Rules.new(), %{from: "e2", to: "e5", promotion: nil}) ==
               {:error, :illegal_move}
    end

    test "rejects moving the opponent's pieces on your turn" do
      assert Rules.play(Rules.new(), %{from: "e7", to: "e5", promotion: nil}) ==
               {:error, :illegal_move}
    end

    test "rejects squares that are not on the board" do
      assert Rules.play(Rules.new(), %{from: "e2", to: "e9", promotion: nil}) ==
               {:error, :illegal_move}

      assert Rules.play(Rules.new(), %{from: "", to: "e4", promotion: nil}) ==
               {:error, :illegal_move}
    end

    test "rejects a move that leaves the king in check" do
      game = fen!("4r1k1/8/8/8/8/8/4N3/1N2K3 w - - 0 1")
      assert Rules.play(game, %{from: "e2", to: "c3", promotion: nil}) == {:error, :illegal_move}
      assert Rules.legal_moves(game, "e2") == []
    end

    test "ignores a promotion piece on a move that does not promote, as chess.js does" do
      {_game, move} = play!(Rules.new(), "e2", "e4", :queen)
      assert move.promotion == nil
    end
  end

  describe "replay/1" do
    test "stops at the first illegal or malformed move" do
      assert Rules.replay(~w(e2e4 e2e4)) == {:error, :illegal_move}
      assert Rules.replay(~w(e2e4 e7e5 nonsense)) == {:error, :illegal_move}
      assert Rules.replay(~w(e2e4 e7e5x)) == {:error, :illegal_move}
    end

    test "round-trips the moves it played through uci/1" do
      ucis = ~w(e2e4 d7d5 e4d5 g8f6 f1b5 c7c6 d5c6 d8d2 b1d2 b7c6 g1f3 c6b5 e1g1)
      assert replay!(ucis) |> Rules.history() |> Enum.map(&Rules.uci/1) == ucis
    end
  end

  describe "checkmate" do
    test "fool's mate is Qh4# and black wins" do
      game = replay!(@fools_mate)

      assert Rules.last_move(game).san == "Qh4#"
      assert Rules.in_check?(game)
      assert Rules.outcome(game) == {:checkmate, :black}
    end

    test "takes precedence over the fifty-move rule on the move that reaches both" do
      {game, move} = play!(fen!("k7/8/1K6/8/8/8/8/7R w - - 99 80"), "h1", "h8")

      assert move.san == "Rh8#"
      assert Rules.outcome(game) == {:checkmate, :white}
    end
  end

  describe "promotion" do
    test "underpromotes on a capture as gxh8=N" do
      game = replay!(~w(h2h4 g7g5 h4g5 g8f6 g5g6 f6e4 g6g7 e4d6 g7h8n))
      move = Rules.last_move(game)

      assert move.san == "gxh8=N"
      assert {move.piece, move.captured, move.promotion} == {:pawn, :rook, :knight}
      assert Rules.uci(move) == "g7h8n"
      assert Rules.board(game)["h8"] == {:white, :knight}
    end

    test "offers all four pieces and requires one to be chosen" do
      game = fen!("4k3/1P6/8/8/8/8/8/4K3 w - - 0 1")

      assert sans(game, "b7") == ["b8=B", "b8=N", "b8=Q+", "b8=R+"]
      assert Rules.play(game, %{from: "b7", to: "b8", promotion: nil}) == {:error, :illegal_move}

      assert Rules.play(game, %{from: "b7", to: "b8", promotion: :king}) ==
               {:error, :illegal_move}
    end
  end

  describe "en passant" do
    test "captures the passed pawn and is written exd6" do
      game = replay!(~w(e2e4 a7a6 e4e5 d7d5))
      assert Rules.fen(game) == "rnbqkbnr/1pp1pppp/p7/3pP3/8/8/PPPP1PPP/RNBQKBNR w KQkq d6 0 3"

      {game, move} = play!(game, "e5", "d6")

      assert move.san == "exd6"
      assert {move.en_passant, move.captured} == {true, :pawn}
      refute Map.has_key?(Rules.board(game), "d5")
    end

    test "omits the en passant square from the FEN when no capture is possible" do
      assert Rules.fen(replay!(~w(e2e4))) ==
               "rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq - 0 1"
    end

    test "is illegal when removing both pawns exposes the king along the rank" do
      game = fen!("8/8/8/K2pP2r/8/8/8/7k w - d6 0 1")

      assert sans(game, "e5") == ["e6"]
      assert Rules.fen(game) == "8/8/8/K2pP2r/8/8/8/7k w - - 0 1"
    end
  end

  describe "castling" do
    test "castles kingside and queenside, moving the rooks and clearing rights" do
      game = fen!("r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1")
      {game, kingside} = play!(game, "e1", "g1")
      {game, queenside} = play!(game, "e8", "c8")

      assert {kingside.san, kingside.castle} == {"O-O", :kingside}
      assert {queenside.san, queenside.castle} == {"O-O-O", :queenside}
      assert Rules.fen(game) == "2kr3r/8/8/8/8/8/8/R4RK1 w - - 2 2"
    end

    test "is not allowed through an attacked square" do
      game = fen!("4kr2/8/8/8/8/8/8/R3K2R w KQ - 0 1")

      assert Rules.play(game, %{from: "e1", to: "g1", promotion: nil}) == {:error, :illegal_move}
      assert {_game, %Move{san: "O-O-O"}} = play!(game, "e1", "c1")
    end

    test "is not allowed out of check" do
      game = fen!("4k3/8/8/8/8/8/8/R3K2r w Q - 0 1")
      assert Rules.play(game, %{from: "e1", to: "c1", promotion: nil}) == {:error, :illegal_move}
    end

    test "is lost for a side once its rook has moved, even if it returns" do
      game = fen!("r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1")
      {game, _} = play!(game, "h1", "h2")
      {game, _} = play!(game, "a8", "a7")
      {game, _} = play!(game, "h2", "h1")
      {game, _} = play!(game, "a7", "a8")

      assert Rules.fen(game) == "r3k2r/8/8/8/8/8/8/R3K2R w Qk - 4 3"
      assert Rules.play(game, %{from: "e1", to: "g1", promotion: nil}) == {:error, :illegal_move}
    end
  end

  describe "SAN" do
    test "disambiguates knights on different files by file: Nbd2" do
      game = replay!(~w(g1f3 a7a6 d2d4 a6a5))
      assert sans(game, "b1") == ["Na3", "Nbd2", "Nc3"]
      assert sans(game, "f3") |> Enum.member?("Nfd2")
    end

    test "disambiguates rooks on the same file by rank: R1a3" do
      game = fen!("4k3/8/8/R7/8/8/8/R3K3 w - - 0 1")
      assert Enum.member?(sans(game, "a1"), "R1a3")
      assert Enum.member?(sans(game, "a5"), "R5a3")
    end

    test "uses the full square when rivals share both the file and the rank: Qa1b2" do
      game = fen!("4k3/8/8/8/8/Q7/8/Q1Q1K3 w - - 0 1")
      assert Enum.member?(sans(game, "a1"), "Qa1b2")
    end

    test "does not disambiguate against a pinned piece" do
      game = fen!("4r1k1/8/8/8/8/8/4N3/1N2K3 w - - 0 1")
      assert Enum.member?(sans(game, "b1"), "Nc3")
    end

    test "marks check with +" do
      assert Rules.last_move(replay!(~w(e2e4 f7f6 d1h5))).san == "Qh5+"
    end
  end

  describe "draws" do
    test "stalemate" do
      assert Rules.outcome(fen!("7k/5Q2/6K1/8/8/8/8/8 b - - 0 1")) == {:draw, :stalemate}
    end

    test "insufficient material: K v K, K+N v K, K+B v K+B with bishops on the same colour" do
      assert Rules.outcome(fen!("8/8/8/4k3/8/8/8/4K3 w - - 0 1")) == {:draw, :insufficient}
      assert Rules.outcome(fen!("8/8/8/4k3/8/8/8/4KN2 w - - 0 1")) == {:draw, :insufficient}
      assert Rules.outcome(fen!("5b2/8/8/4k3/8/8/8/2B1K3 w - - 0 1")) == {:draw, :insufficient}
    end

    test "sufficient material: bishops on opposite colours, two knights, a rook, a pawn" do
      assert Rules.outcome(fen!("2b5/8/8/4k3/8/8/8/2B1K3 w - - 0 1")) == :ongoing
      assert Rules.outcome(fen!("8/8/8/4k3/8/8/8/1N2KN2 w - - 0 1")) == :ongoing
      assert Rules.outcome(fen!("8/8/8/4k3/8/8/8/R3K3 w - - 0 1")) == :ongoing
      assert Rules.outcome(fen!("8/8/8/4k3/8/8/4P3/4K3 w - - 0 1")) == :ongoing
    end

    test "threefold repetition by knight shuffle, not before the third occurrence" do
      assert Rules.outcome(replay!(@knight_shuffle ++ Enum.take(@knight_shuffle, 3))) == :ongoing
      assert Rules.outcome(replay!(@knight_shuffle ++ @knight_shuffle)) == {:draw, :threefold}
    end

    test "fifty-move rule at the hundredth quiet half-move, reset by a pawn move or a capture" do
      game = fen!("8/8/8/4k3/n7/8/4P3/R3K3 w - - 99 80")
      {quiet, _} = play!(game, "a1", "a2")
      {pushed, _} = play!(game, "e2", "e3")
      {captured, _} = play!(game, "a1", "a4")

      assert Rules.outcome(quiet) == {:draw, :fifty_move}
      assert Rules.outcome(pushed) == :ongoing
      assert Rules.outcome(captured) == :ongoing
      assert Rules.fen(captured) == "8/8/8/4k3/R7/8/4P3/4K3 b - - 0 80"
    end
  end

  describe "from_fen/1" do
    test "rejects malformed positions" do
      for fen <- [
            "",
            "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP w KQkq - 0 1",
            "rnbqkbnr/pppppppp/9/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
            "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQQBNR w KQkq - 0 1",
            "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR x KQkq - 0 1",
            "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w kqKQ - 0 1",
            "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq e3 0 1",
            "Pnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
          ] do
        assert Rules.from_fen(fen) == {:error, :invalid_fen}, fen
      end
    end
  end
end
