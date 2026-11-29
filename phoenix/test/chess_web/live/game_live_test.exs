defmodule ChessWeb.GameLiveTest do
  use ChessWeb.ConnCase

  import Phoenix.LiveViewTest

  alias Chess.Games

  defp browser(id), do: Plug.Test.init_test_session(build_conn(), %{"browser_id" => id})

  defp create(color) do
    {:ok, home, _html} = live(browser("white-browser"), ~p"/")
    home |> element(~s{[role=radio]}, color) |> render_click()

    {:error, {:live_redirect, %{to: "/g/" <> id}}} =
      home |> element("button", "Create game") |> render_click()

    {:ok, creator, _html} = live(browser("white-browser"), ~p"/g/#{id}")
    {id, creator}
  end

  defp start do
    {id, white} = create("White")
    {:ok, black, _html} = live(browser("black-browser"), ~p"/g/#{id}")
    {id, white, black}
  end

  defp click(view, square), do: view |> element(~s{[data-square="#{square}"]}) |> render_click()

  defp play(view, uci) do
    click(view, String.slice(uci, 0, 2))
    click(view, String.slice(uci, 2, 2))
  end

  defp dot?(view, square),
    do: has_element?(view, ~s{[data-square="#{square}"] [data-move-target]})

  defp fools_mate(white, black) do
    for {view, uci} <- [{white, "f2f3"}, {black, "e7e5"}, {white, "g2g4"}, {black, "d8h4"}],
        do: play(view, uci)
  end

  test "the creator waits, the second browser takes the other side, and both see whose turn it is" do
    {id, white} = create("White")
    assert render(white) =~ "Waiting for your opponent"
    assert render(white) =~ "Copy invite link"

    {:ok, black, _html} = live(browser("black-browser"), ~p"/g/#{id}")
    assert render(white) =~ "Your move"
    assert render(black) =~ "Their move"
    assert has_element?(white, "span", "Online")
  end

  test "selecting a piece shows its legal targets and nothing else" do
    {_id, white, _black} = start()
    click(white, "e2")
    assert dot?(white, "e3") and dot?(white, "e4")
    refute dot?(white, "e5")
  end

  test "fool's mate ends the game for both players and lists the mating move" do
    {_id, white, black} = start()
    fools_mate(white, black)

    assert has_element?(white, ~s{[role=dialog][aria-label="Game over"]}, "You lost")

    assert has_element?(
             white,
             ~s{[role=dialog]},
             "Your king is under attack and has no move that escapes."
           )

    assert has_element?(black, ~s{[role=dialog]}, "You won")
    assert has_element?(black, ~s{[role=dialog]}, "Your opponent's king")
    assert render(white) =~ "Qh4#"
    assert render(white) =~ "Queen d8 to h4, checkmate"

    white |> element(~s{[role=dialog] button}, "See the final position") |> render_click()
    refute has_element?(white, ~s{[role=dialog][aria-label="Game over"]})
  end

  test "a blocking move is offered while in check, and the king's square is not a target" do
    {_id, white, black} = start()
    for {view, uci} <- [{white, "e2e4"}, {black, "f7f6"}, {white, "d1h5"}], do: play(view, uci)
    click(black, "g7")
    assert dot?(black, "g6")
    refute dot?(black, "e8")
  end

  test "a pawn reaching the last rank asks which piece it becomes" do
    {_id, white, black} = start()

    for {uci, i} <- Enum.with_index(~w(h2h4 g7g5 h4g5 h7h6 g5h6 f8g7 h6g7 g8f6)),
        do: play(if(rem(i, 2) == 0, do: white, else: black), uci)

    play(white, "g7h8")
    assert has_element?(white, ~s{[role=dialog][aria-label="Choose promotion piece"]})
    white |> element(~s{button[aria-label="Promote to knight"]}) |> render_click()
    assert render(black) =~ "gxh8=N"
  end

  test "resigning asks first, and Keep playing cancels" do
    {_id, white, black} = start()
    white |> element("button", "Resign") |> render_click()
    assert has_element?(white, "[role=alertdialog]", "Resign this game?")
    white |> element("[role=alertdialog] button", "Keep playing") |> render_click()
    refute has_element?(white, "[role=alertdialog]")

    white |> element("button", "Resign") |> render_click()
    white |> element("[role=alertdialog] button", "Resign") |> render_click()
    assert has_element?(white, ~s{[role=dialog]}, "You resigned.")
    assert has_element?(black, ~s{[role=dialog]}, "Your opponent resigned.")
  end

  test "a rematch swaps colours, and the loser and a spectator can follow it" do
    {id, white, black} = start()
    {:ok, viewer, _html} = live(browser("spectator-browser"), ~p"/g/#{id}")
    fools_mate(white, black)

    {:error, {:live_redirect, %{to: rematch_path}}} =
      black |> element(~s{[role=dialog] button}, "Rematch") |> render_click()

    assert has_element?(white, ~s{[role=dialog]}, "Your opponent wants a rematch.")

    assert {:error, {:live_redirect, %{to: ^rematch_path}}} =
             white |> element(~s{[role=dialog] button}, "Play rematch") |> render_click()

    assert {:error, {:live_redirect, %{to: ^rematch_path}}} =
             viewer |> element(~s{[role=dialog] button}, "Watch the rematch") |> render_click()

    {:ok, new_white, _} = live(browser("black-browser"), rematch_path)
    {:ok, new_black, _} = live(browser("white-browser"), rematch_path)
    assert render(new_white) =~ "Your move"
    assert render(new_black) =~ "Their move"
  end

  test "a spectator sees the game but cannot select pieces or resign" do
    {id, white, _black} = start()
    play(white, "e2e4")
    {:ok, viewer, _html} = live(browser("spectator-browser"), ~p"/g/#{id}")

    assert render(viewer) =~ "Black to move"
    assert render(viewer) =~ "Pawn e2 to e4"
    click(viewer, "e7")
    refute dot?(viewer, "e5")
    refute has_element?(viewer, "button", "Resign")
  end

  test "an unknown game id shows Game not found" do
    {:ok, view, _html} = live(browser("anyone"), ~p"/g/zzzzzzzzzz")
    assert render(view) =~ "Game not found"
  end

  test "an expired game disappears from the open page" do
    {id, white, _black} = start()
    Chess.Repo.query!("UPDATE games SET updated_at = '2000-01-01T00:00:00' WHERE id = ?", [id])
    assert Chess.Games.Sweeper.sweep() == 1
    assert render(white) =~ "Game not found"
  end

  test "appearance is per browser and survives a reload" do
    {id, white, black} = start()
    white |> element(~s{button[aria-label=Appearance]}) |> render_click()
    assert has_element?(white, ~s{[role=radio][aria-checked=true]}, "System")
    white |> element(~s{[role=radio]}, "Dark") |> render_click()
    white |> element(~s{[role=radio]}, "Caveman") |> render_click()
    assert has_element?(white, ~s{ul[aria-label="Caveman piece key"]})

    {:ok, reloaded, _html} = live(browser("white-browser"), ~p"/g/#{id}")
    assert has_element?(reloaded, "div.dark")
    refute has_element?(black, "div.dark")
  end

  test "a move made against an out-of-date copy of the game is rejected, not applied twice" do
    {id, _white, _black} = start()
    {:ok, before} = Games.get_game(id)
    {:ok, _} = Games.move_piece(before, "white-browser", "e2", "e4")
    assert {:error, %Ash.Error.Invalid{}} = Games.move_piece(before, "white-browser", "d2", "d4")
    assert {:ok, %{moves: ["e2e4"]}} = Games.get_game(id)
  end
end
