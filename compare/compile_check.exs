defmodule CompileCheck do
  @root Path.expand("..", __DIR__)
  @phoenix Path.join(@root, "phoenix")
  @ts_ref "45e7a9d"
  @ts_dir Path.join(System.tmp_dir!(), "chess-ts-#{@ts_ref}")

  @mutations [
    %{
      id: "status-literal-typo",
      bug: "A status literal is misspelled where the UI decides whether Resign is shown.",
      ts: {"src/pages/game.tsx", "const canResign = isPlayer && view.status.kind === 'active'", "const canResign = isPlayer && view.status.kind === 'actve'"},
      ex: {"lib/chess_web/live/game_live.ex", "defp can_resign?(you, :active), do: you != :spectator", "defp can_resign?(you, :actve), do: you != :spectator"}
    },
    %{
      id: "unknown-end-reason",
      bug: "The rules produce an end reason the UI has no text or explanation for.",
      ts: {"src/shared/game.ts", "reason: 'stalemate' }", "reason: 'timeout' }"},
      ex: {"lib/chess/games/match.ex", "{:draw, reason} -> {:over, :draw, reason}", "{:draw, _reason} -> {:over, :draw, :timeout}"}
    },
    %{
      id: "field-typo",
      bug: "A field of a played move is misspelled when describing it.",
      ts: {"src/lib/describe-move.ts", "const action = move.captured ?", "const action = move.captued ?"},
      ex: {"lib/chess_web/move_text.ex", "if move.captured, do: \"takes", "if move.captued, do: \"takes"}
    },
    %{
      id: "missing-argument",
      bug: "The player identity is left out when a move is submitted.",
      ts: {"worker/game-room.ts", "applyMove(record, attachment.token, { from: msg.from, to: msg.to, promotion: msg.promotion })", "applyMove(record, { from: msg.from, to: msg.to, promotion: msg.promotion })"},
      ex: {"lib/chess_web/live/game_live.ex", "&Games.move_piece(&1, player, from, to, promotion)", "&Games.move_piece(&1, from, to, promotion)"}
    },
    %{
      id: "swapped-arguments",
      bug: "The game and the player are passed in the wrong order when working out the viewer's seat.",
      ts: {"worker/game-room.ts", "color: colorOf(joined, msg.token)", "color: colorOf(msg.token, joined)"},
      ex: {"lib/chess_web/live/game_live.ex", "you: Match.seat_of(game, socket.assigns.browser_id),", "you: Match.seat_of(socket.assigns.browser_id, game),"}
    },
    %{
      id: "unknown-client-message",
      bug: "The Resign button sends a message name the server does not handle.",
      ts: {"src/pages/game.tsx", "send({ type: 'resign' })", "send({ type: 'resing' })"},
      ex: {"lib/chess_web/live/game_live.ex", ~s|phx-click="resign_confirm"|, ~s|phx-click="resing_confirm"|}
    },
    %{
      id: "undefined-ui-state",
      bug: "The game-over overlay reads a misspelled piece of UI state.",
      ts: {"src/pages/game.tsx", "view.status.kind === 'over' && !reviewing && (", "view.status.kind === 'over' && !reviwing && ("},
      ex: {"lib/chess_web/live/game_live.ex", "and not @reviewing}", "and not @reviwing}"}
    },
    %{
      id: "invalid-component-option",
      bug: "The Resign button asks for a button variant that does not exist.",
      ts: {"src/pages/game.tsx", ~s|<Button variant="outline">|, ~s|<Button variant="outlined">|},
      ex: {"lib/chess_web/live/game_live.ex", ~s|variant={:outline} phx-click="resign_prompt"|, ~s|variant={:outlined} phx-click="resign_prompt"|}
    },
    %{
      id: "missing-required-input",
      bug: "The board is rendered without its orientation.",
      ts: {"src/pages/game.tsx", "            orientation={orientation}\n", ""},
      ex: {"lib/chess_web/live/game_live.ex", "              orientation={@orientation}\n", ""}
    },
    %{
      id: "unchecked-optional",
      bug: "Following a rematch no longer checks that one exists.",
      ts: {"src/pages/game.tsx", "onJoin={() => rematch && joinRematch(rematch.id, you, token)}", "onJoin={() => joinRematch(rematch.id, you, token)}"},
      ex: {"lib/chess_web/live/game_live.ex", "      )\n      when is_binary(next),\n      do: {:noreply, push_navigate", "      ),\n      do: {:noreply, push_navigate"}
    },
    %{
      id: "misspelled-function",
      bug: "The position is loaded through a function name that does not exist.",
      ts: {"src/pages/game.tsx", "useMemo(() => loadPosition(view.pgn)", "useMemo(() => loadPositon(view.pgn)"},
      ex: {"lib/chess_web/live/game_live.ex", "position = Match.position(game)", "position = Match.positon(game)"}
    },
    %{
      id: "disjoint-comparison",
      bug: "Whose turn it is gets compared against a value of the wrong type, so it is never equal.",
      ts: {"src/pages/game.tsx", ": turn === you ? 'Your move'", ": turn === 'white' ? 'Your move'"},
      ex: {"lib/chess_web/live/game_live.ex", ~s|turn == you -> "Your move"|, ~s|turn == "white" -> "Your move"|}
    },
    %{
      id: "unknown-stored-field",
      bug: "A write to the stored game names a field the record does not have.",
      ts: {"src/shared/game.ts", "seats[creatorColor] = { token: creatorToken }", "seats[creatorColor] = { tokn: creatorToken }"},
      ex: {"lib/chess/games/game.ex", "accept [:white, :black]", "accept [:whte, :black]"}
    },
    %{
      id: "wrong-result-shape",
      bug: "A rules result is unpacked with a shape the rules never return.",
      ts: {"worker/game-room.ts", "const joined = joinGame(record, msg.token).record", "const joined = joinGame(record, msg.token).game"},
      ex: {"lib/chess/games/commands.ex", "{:ok, moves} -> Changeset.force_change_attribute(changeset, :moves, moves)", "{:ok, moves, _played} -> Changeset.force_change_attribute(changeset, :moves, moves)"}
    },
    %{
      id: "boundary-literal-typo",
      bug: "The server misspells the 'random' colour choice, so picking Random never matches.",
      ts: {"worker/index.ts", "body.data.color === 'random'", "body.data.color === 'randm'"},
      ex: {"lib/chess/games/commands.ex", ":random -> Enum.random([:white, :black])", ":randm -> Enum.random([:white, :black])"}
    }
  ]

  def main(args) do
    {status, 0} = System.cmd("git", ["status", "--porcelain", "--", "phoenix/lib"], cd: @root)
    if status != "", do: abort("phoenix/lib has uncommitted changes; commit or stash them first")

    mutations = if args == [], do: @mutations, else: Enum.filter(@mutations, &(&1.id in args))
    checkout_ts!()

    try do
      for side <- [:ts, :ex], do: baseline!(side)
      rows = Enum.map(mutations, fn m -> {m, run(m, :ts), run(m, :ex)} end)
      report = render(rows)
      File.write!(Path.join(__DIR__, "compile-results.md"), report)
      IO.puts(report)
    after
      System.cmd("git", ["worktree", "remove", "--force", @ts_dir], cd: @root, stderr_to_stdout: true)
    end
  end

  defp checkout_ts! do
    System.cmd("git", ["worktree", "remove", "--force", @ts_dir], cd: @root, stderr_to_stdout: true)
    File.rm_rf!(@ts_dir)

    with {:ok, _} <- shell(~w(git worktree add --detach #{@ts_dir} #{@ts_ref}), @root),
         {:ok, _} <- shell(~w(corepack pnpm install --frozen-lockfile), @ts_dir) do
      :ok
    else
      {:error, output} -> abort("could not check out the TypeScript app at #{@ts_ref}:\n#{output}")
    end
  end

  defp baseline!(side) do
    case compile(side) do
      {:ok, _} -> :ok
      {:error, output} -> abort("#{side} does not compile cleanly before any mutation:\n#{output}")
    end
  end

  defp run(%{id: id} = mutation, side) do
    {file, old, new} = Map.fetch!(mutation, side)
    path = Path.join(base(side), file)
    original = File.read!(path)

    case :binary.matches(original, old) do
      [_one] -> :ok
      found -> abort("#{id}/#{side}: expected one match of #{inspect(old)} in #{file}, found #{length(found)}")
    end

    try do
      File.write!(path, String.replace(original, old, new))
      IO.puts(:stderr, "#{id} #{side} ...")

      case compile(side) do
        {:ok, _output} -> {:missed, nil}
        {:error, output} -> {:caught, first_diagnostic(side, output)}
      end
    after
      File.write!(path, original)
    end
  end

  defp base(:ts), do: @ts_dir
  defp base(:ex), do: @phoenix

  defp compile(:ts), do: shell(~w(corepack pnpm exec tsc -b), @ts_dir)
  defp compile(:ex), do: shell(~w(mix compile --warnings-as-errors --force), @phoenix)

  defp shell([cmd | args], dir) do
    case System.cmd(cmd, args, cd: dir, stderr_to_stdout: true) do
      {output, 0} -> {:ok, output}
      {output, _} -> {:error, output}
    end
  end

  defp first_diagnostic(:ts, output) do
    output |> String.split("\n") |> Enum.find("", &(&1 =~ "error TS")) |> String.replace(~r/^.*error /, "") |> String.trim()
  end

  defp first_diagnostic(:ex, output) do
    output
    |> String.split("\n")
    |> Enum.drop_while(&(not (&1 =~ ~r/^\s*(warning|error)[: ]/ or &1 =~ "** (")))
    |> Enum.reject(&(String.trim(&1) in ["", "│"]))
    |> Enum.take(1)
    |> Enum.map_join(&String.trim/1)
  end

  defp render(rows) do
    tally = fn side -> Enum.count(rows, &match?({:caught, _}, elem(&1, side))) end

    header = """
    # Which compiler catches the bug?

    Generated by `elixir compare/compile_check.exs`. Each row plants one bug in the TypeScript app
    at commit `#{@ts_ref}` and in the Phoenix app, and runs only the compiler: `tsc -b` for TypeScript, `mix compile --warnings-as-errors --force` for Elixir.
    Tests, linters and the running app play no part.

    TypeScript caught #{tally.(1)} of #{length(rows)}. Elixir caught #{tally.(2)} of #{length(rows)}.

    | Bug | tsc | mix compile |
    | --- | --- | --- |
    """

    body =
      Enum.map_join(rows, "\n", fn {m, ts, ex} -> "| **#{m.id}**. #{m.bug} | #{cell(ts)} | #{cell(ex)} |" end)

    details =
      Enum.map_join(rows, "\n\n", fn {m, ts, ex} ->
        "### #{m.id}\n\n#{m.bug}\n\n- TypeScript: #{detail(ts)}\n- Elixir: #{detail(ex)}"
      end)

    header <> body <> "\n\n## Diagnostics\n\n" <> details <> "\n"
  end

  defp cell({:caught, _}), do: "caught"
  defp cell({:missed, _}), do: "**missed**"

  defp detail({:caught, message}), do: "caught. `#{String.replace(message, "`", "'")}`"
  defp detail({:missed, _}), do: "compiled cleanly, so the bug would ship"

  defp abort(message) do
    IO.puts(:stderr, message)
    System.halt(1)
  end
end

CompileCheck.main(System.argv())
