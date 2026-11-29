defmodule ChessWeb.GameLive do
  use ChessWeb, :live_view

  alias Chess.Games
  alias Chess.Games.{Game, Match}
  alias Chess.Rules
  alias ChessWeb.{Board, MoveText, Presence, Themes}

  @promotions %{"queen" => :queen, "rook" => :rook, "bishop" => :bishop, "knight" => :knight}

  def mount(%{"id" => id}, _session, socket) do
    socket =
      assign(socket,
        id: id,
        selection: :idle,
        reviewing: false,
        confirming_resign: false,
        error: nil,
        copied: false
      )

    case Games.get_game!(id) do
      nil -> {:ok, assign(socket, game: nil)}
      %Game{} = game -> {:ok, socket |> enter(game) |> show(game)}
    end
  end

  def handle_params(_params, uri, socket), do: {:noreply, assign(socket, :invite_url, uri)}

  defp enter(socket, game) do
    if connected?(socket) do
      Phoenix.PubSub.subscribe(Chess.PubSub, "game:" <> game.id)
      Phoenix.PubSub.subscribe(Chess.PubSub, Presence.topic(game.id))
      game = join(game, socket.assigns.browser_id)

      {:ok, _} =
        Presence.track(self(), Presence.topic(game.id), socket.id, %{
          seat: Match.seat_of(game, socket.assigns.browser_id)
        })

      socket
    else
      socket
    end
  end

  defp join(game, player) do
    case Match.seat_open_for(game, player) do
      {:ok, _seat} ->
        {:ok, joined} = Games.command(game.id, &Games.join_game(&1, player))
        joined

      :none ->
        game
    end
  end

  defp show(socket, %Game{} = game) do
    position = Match.position(game)
    previous = socket.assigns[:game]
    moved? = is_struct(previous, Game) and previous.moves != game.moves

    assign(socket,
      game: game,
      position: position,
      status: Match.status(game, position),
      you: Match.seat_of(game, socket.assigns.browser_id),
      connected: Presence.connected(game.id),
      selection: if(moved?, do: :idle, else: socket.assigns.selection)
    )
  end

  def handle_info(
        %Phoenix.Socket.Broadcast{
          event: "updated",
          payload: %Ash.Notifier.Notification{data: %Game{} = game}
        },
        socket
      ),
      do: {:noreply, socket |> assign(:error, nil) |> show(game)}

  def handle_info(%Phoenix.Socket.Broadcast{event: "destroyed"}, socket),
    do: {:noreply, assign(socket, :game, nil)}

  def handle_info(%Phoenix.Socket.Broadcast{event: "presence_diff"}, socket),
    do: {:noreply, assign(socket, :connected, Presence.connected(socket.assigns.id))}

  def handle_info(:uncopy, socket), do: {:noreply, assign(socket, :copied, false)}

  def handle_event("square", %{"square" => <<file, rank>> = square}, socket)
      when file in ?a..?h and rank in ?1..?8 do
    if interactive?(socket.assigns), do: click(socket, square), else: {:noreply, socket}
  end

  def handle_event(
        "promote",
        %{"piece" => piece},
        %{assigns: %{selection: {:promoting, from, to}}} = socket
      )
      when is_map_key(@promotions, piece),
      do: submit(socket, from, to, Map.fetch!(@promotions, piece))

  def handle_event("cancel_promotion", _params, socket),
    do: {:noreply, assign(socket, :selection, :idle)}

  def handle_event("resign_prompt", _params, socket),
    do: {:noreply, assign(socket, :confirming_resign, true)}

  def handle_event("resign_cancel", _params, socket),
    do: {:noreply, assign(socket, :confirming_resign, false)}

  def handle_event("resign_confirm", _params, socket) do
    socket = assign(socket, :confirming_resign, false)
    player = socket.assigns.browser_id
    respond(socket, Games.command(socket.assigns.id, &Games.resign_game(&1, player)))
  end

  def handle_event("review", _params, socket), do: {:noreply, assign(socket, :reviewing, true)}

  def handle_event("rematch", _params, socket) do
    player = socket.assigns.browser_id

    case Games.command(socket.assigns.id, &Games.request_rematch(&1, player)) do
      {:ok, %Game{rematch_id: next}} when is_binary(next) ->
        {:noreply, push_navigate(socket, to: ~p"/g/#{next}")}

      other ->
        respond(socket, other)
    end
  end

  def handle_event(
        "follow_rematch",
        _params,
        %{assigns: %{game: %Game{rematch_id: next}}} = socket
      )
      when is_binary(next),
      do: {:noreply, push_navigate(socket, to: ~p"/g/#{next}")}

  def handle_event("copied", _params, socket) do
    Process.send_after(self(), :uncopy, 2000)
    {:noreply, assign(socket, :copied, true)}
  end

  defp click(socket, square) do
    %{position: position, selection: selection, you: you} = socket.assigns
    owns? = match?({^you, _}, Map.get(Rules.board(position), square))

    case selection do
      {:selected, from} when from != square ->
        cond do
          Enum.any?(Rules.legal_moves(position, from), &(&1.to == square)) ->
            try_move(socket, from, square)

          owns? ->
            {:noreply, assign(socket, :selection, {:selected, square})}

          true ->
            {:noreply, assign(socket, :selection, :idle)}
        end

      {:selected, ^square} ->
        {:noreply, assign(socket, :selection, :idle)}

      _ ->
        {:noreply, assign(socket, :selection, if(owns?, do: {:selected, square}, else: :idle))}
    end
  end

  defp try_move(socket, from, to) do
    candidates = socket.assigns.position |> Rules.legal_moves(from) |> Enum.filter(&(&1.to == to))

    if Enum.any?(candidates, & &1.promotion),
      do: {:noreply, assign(socket, :selection, {:promoting, from, to})},
      else: submit(socket, from, to, nil)
  end

  defp submit(socket, from, to, promotion) do
    player = socket.assigns.browser_id
    socket = assign(socket, :selection, :idle)

    respond(
      socket,
      Games.command(socket.assigns.id, &Games.move_piece(&1, player, from, to, promotion))
    )
  end

  defp respond(socket, {:ok, %Game{} = game}),
    do: {:noreply, socket |> assign(:error, nil) |> show(game)}

  defp respond(socket, {:error, :not_found}), do: {:noreply, assign(socket, :game, nil)}
  defp respond(socket, {:error, code}), do: {:noreply, assign(socket, :error, code)}

  defp interactive?(%{you: you, status: :active, position: position})
       when you in [:white, :black],
       do: Rules.turn(position) == you

  defp interactive?(_assigns), do: false

  def render(%{game: nil} = assigns) do
    ~H"""
    <Layouts.app preference={@preference} appearance_open={@appearance_open}>
      <.card class="mx-auto mt-16 max-w-sm text-center">
        <.card_header
          title="Game not found"
          description="This link is wrong or the game expired after a few days of inactivity."
        />
        <.card_content>
          <.button phx-click={JS.navigate(~p"/")}>Start a new game</.button>
        </.card_content>
      </.card>
    </Layouts.app>
    """
  end

  def render(assigns) do
    assigns =
      assign(assigns,
        orientation: if(assigns.you == :black, do: :black, else: :white),
        headline: headline(assigns.status, assigns.you, assigns.position),
        theme: Themes.get(assigns.preference.board_theme),
        interactive: interactive?(assigns),
        history: Rules.history(assigns.position)
      )

    ~H"""
    <Layouts.app preference={@preference} appearance_open={@appearance_open}>
      <div class="grid gap-4 md:grid-cols-[minmax(0,1fr)_18rem] md:items-start lg:grid-cols-[minmax(0,1fr)_20rem]">
        <div class="mx-auto flex w-full max-w-[min(100%,calc(100svh-10rem))] flex-col gap-2 md:max-w-[min(100%,calc(100svh-9rem))]">
          <.player_strip
            game={@game}
            you={@you}
            connected={@connected}
            color={Match.opponent(@orientation)}
          />
          <div class="relative">
            <Board.board
              position={@position}
              orientation={@orientation}
              theme={@theme}
              selection={@selection}
              you={@you}
              interactive={@interactive}
            />
            <div
              :if={match?({:over, _, _}, @status) and not @reviewing}
              class="absolute inset-0 z-20 flex items-center justify-center rounded-lg bg-black/45 p-4 backdrop-blur-[1px]"
            >
              <div
                role="dialog"
                aria-label="Game over"
                class="bg-popover w-full max-w-xs rounded-xl p-5 text-center shadow-xl"
              >
                <p class="text-muted-foreground text-xs font-medium tracking-wide uppercase">
                  Game over
                </p>
                <p class="mt-1 text-2xl font-semibold">{elem(@headline, 0)}</p>
                <p :if={elem(@headline, 1)} class="text-muted-foreground text-sm">
                  {elem(@headline, 1)}
                </p>
                <p class="mt-3 text-sm">{explain(@status, @you)}</p>
                <div class="mt-4 flex flex-col gap-2">
                  <.end_actions you={@you} game={@game} />
                  <.button variant={:ghost} phx-click="review">See the final position</.button>
                </div>
              </div>
            </div>
          </div>
          <.player_strip game={@game} you={@you} connected={@connected} color={@orientation} />
        </div>

        <div class="flex flex-col gap-4">
          <.card size={:sm}>
            <.card_header
              title={elem(@headline, 0)}
              title_class="text-xl"
              description={elem(@headline, 1)}
            />
            <.card_content
              :if={@error || can_resign?(@you, @status) || over?(@status)}
              class="flex flex-col gap-3"
            >
              <p :if={@error} class="text-destructive text-sm">{error_text(@error)}</p>
              <.button :if={can_resign?(@you, @status)} variant={:outline} phx-click="resign_prompt">
                <.icon name="hero-flag" /> Resign
              </.button>
              <.end_actions :if={over?(@status)} you={@you} game={@game} />
            </.card_content>
          </.card>

          <.card
            :if={@status == :waiting and @you != :spectator}
            size={:sm}
            class="ring-primary/30 ring-2"
          >
            <.card_header
              title="Invite a friend"
              description="Whoever opens this link plays the other side."
            />
            <.card_content class="flex flex-col gap-2">
              <code class="bg-muted truncate rounded-md px-2 py-1.5 text-xs">{@invite_url}</code>
              <.button
                size={:lg}
                data-copy={@invite_url}
                phx-click={JS.dispatch("chess:copy") |> JS.push("copied")}
              >
                <.icon name={if @copied, do: "hero-check", else: "hero-clipboard"} />
                {if @copied, do: "Copied", else: "Copy invite link"}
              </.button>
            </.card_content>
          </.card>

          <.card size={:sm}>
            <.card_header title="Moves" />
            <.card_content>
              <p :if={@history == []} class="text-muted-foreground text-sm">No moves yet.</p>
              <div :if={@history != []} class="flex max-h-72 flex-col-reverse overflow-y-auto">
                <ol class="flex flex-col gap-1 text-sm">
                  <li :for={{move, i} <- Enum.with_index(@history)} class="flex items-baseline gap-2">
                    <span class="text-muted-foreground w-6 shrink-0 text-right tabular-nums">
                      {if rem(i, 2) == 0, do: "#{div(i, 2) + 1}."}
                    </span>
                    <span
                      aria-label={color_name(move.color)}
                      class="w-5 shrink-0 text-center text-lg leading-none"
                    >
                      {MoveText.glyph(move.color, move.piece)}
                    </span>
                    <span class="flex-1">{MoveText.describe(move)}</span>
                    <span
                      class="text-muted-foreground font-mono text-xs"
                      title="Standard chess notation"
                    >{move.san}</span>
                  </li>
                </ol>
              </div>
            </.card_content>
          </.card>
        </div>
      </div>

      <div
        :if={@confirming_resign}
        class="fixed inset-0 z-50 flex items-center justify-center bg-black/10 p-4 backdrop-blur-xs"
        phx-window-keydown="resign_cancel"
        phx-key="Escape"
      >
        <div
          role="alertdialog"
          aria-modal="true"
          aria-labelledby="resign-title"
          aria-describedby="resign-description"
          class="bg-popover ring-foreground/10 grid w-full max-w-xs gap-4 rounded-xl p-4 ring-1"
          phx-click-away="resign_cancel"
        >
          <div class="grid gap-1.5 text-center">
            <h2 id="resign-title" class="text-base font-medium">Resign this game?</h2>
            <p id="resign-description" class="text-muted-foreground text-sm">
              Your opponent wins. This cannot be undone.
            </p>
          </div>
          <div class="grid grid-cols-2 gap-2">
            <.button variant={:outline} phx-click="resign_cancel">Keep playing</.button>
            <.button variant={:destructive} phx-click="resign_confirm">Resign</.button>
          </div>
        </div>
      </div>
    </Layouts.app>
    """
  end

  attr :game, Game, required: true
  attr :you, :atom, required: true
  attr :connected, :map, required: true
  attr :color, :atom, required: true

  defp player_strip(assigns) do
    seated? =
      is_binary(
        Map.fetch!(%{white: assigns.game.white, black: assigns.game.black}, assigns.color)
      )

    assigns =
      assign(assigns,
        presence:
          if(seated?,
            do: if(assigns.connected[assigns.color], do: :online, else: :offline),
            else: :empty
          )
      )

    ~H"""
    <div class="flex items-center justify-between gap-2 px-1 text-sm">
      <div class="flex items-center gap-2">
        <span
          aria-hidden="true"
          class={[
            "size-4 rounded-full border",
            if(@color == :white,
              do: "border-neutral-400 bg-white",
              else: "border-neutral-600 bg-neutral-900"
            )
          ]}
        />
        <span class="font-medium">{seat_label(@you, @color)}</span>
        <span :if={@you != :spectator} class="text-muted-foreground">{color_name(@color)}</span>
      </div>
      <.badge
        :if={@you != @color}
        variant={if @presence == :online, do: :secondary, else: :outline}
        class="gap-1.5"
      >
        <span
          aria-hidden="true"
          class={[
            "size-2 rounded-full",
            case @presence do
              :online -> "bg-emerald-500"
              :offline -> "bg-amber-500"
              :empty -> "bg-muted-foreground/40"
            end
          ]}
        />
        {presence_text(@presence)}
      </.badge>
    </div>
    """
  end

  attr :you, :atom, required: true
  attr :game, Game, required: true

  defp end_actions(%{you: :spectator} = assigns) do
    ~H"""
    <.button :if={@game.rematch_id} phx-click="follow_rematch">Watch the rematch</.button>
    <.button :if={!@game.rematch_id} phx-click={JS.navigate(~p"/")}><.icon name="hero-plus" />
    New game</.button>
    """
  end

  defp end_actions(assigns) do
    ~H"""
    <p :if={@game.rematch_id && @game.rematch_by != @you} class="text-sm font-medium">
      Your opponent wants a rematch.
    </p>
    <.button :if={@game.rematch_id} phx-click="follow_rematch"><.icon name="hero-arrow-path" />
    Play rematch</.button>
    <.button :if={!@game.rematch_id} phx-click="rematch"><.icon name="hero-arrow-path" /> Rematch</.button>
    <.button variant={:outline} phx-click={JS.navigate(~p"/")}><.icon name="hero-plus" /> New game</.button>
    """
  end

  defp over?({:over, _, _}), do: true
  defp over?(_status), do: false

  defp can_resign?(you, :active), do: you != :spectator
  defp can_resign?(_you, _status), do: false

  @spec headline(Match.status(), Match.seat(), Rules.Game.t()) :: {String.t(), String.t() | nil}
  defp headline(:waiting, :spectator, _position), do: {"Waiting for a second player", nil}

  defp headline(:waiting, _you, _position),
    do: {"Waiting for your opponent", "Send them the invite link to start."}

  defp headline(:active, you, position) do
    turn = Rules.turn(position)

    title =
      cond do
        you == :spectator -> "#{color_name(turn)} to move"
        turn == you -> "Your move"
        true -> "Their move"
      end

    {title, if(Rules.in_check?(position), do: "Check!")}
  end

  defp headline({:over, :draw, reason}, _you, _position), do: {"Draw", reason_text(reason)}

  defp headline({:over, {:winner, winner}, reason}, :spectator, _position),
    do: {"#{color_name(winner)} wins", reason_text(reason)}

  defp headline({:over, {:winner, you}, reason}, you, _position),
    do: {"You won", reason_text(reason)}

  defp headline({:over, {:winner, _}, reason}, _you, _position),
    do: {"You lost", reason_text(reason)}

  @spec reason_text(Match.reason()) :: String.t()
  defp reason_text(:checkmate), do: "by checkmate"
  defp reason_text(:resign), do: "by resignation"
  defp reason_text(:stalemate), do: "by stalemate"
  defp reason_text(:threefold), do: "by threefold repetition"
  defp reason_text(:insufficient), do: "by insufficient material"
  defp reason_text(:fifty_move), do: "by the fifty-move rule"

  @spec explain(Match.status(), Match.seat()) :: String.t()
  defp explain({:over, {:winner, winner}, :checkmate}, you) do
    loser = Match.opponent(winner)

    owner =
      cond do
        you == loser -> "Your"
        you == :spectator -> "#{color_name(loser)}'s"
        true -> "Your opponent's"
      end

    "#{owner} king is under attack and has no move that escapes."
  end

  defp explain({:over, {:winner, winner}, :resign}, you) do
    loser = Match.opponent(winner)

    cond do
      you == loser -> "You resigned."
      you == :spectator -> "#{color_name(loser)} resigned."
      true -> "Your opponent resigned."
    end
  end

  defp explain({:over, :draw, :stalemate}, _you),
    do: "The player to move has no legal move but is not in check, so nobody wins."

  defp explain({:over, :draw, :threefold}, _you),
    do: "The same position came up three times, so nobody wins."

  defp explain({:over, :draw, :insufficient}, _you),
    do: "Neither side has enough pieces left to checkmate, so nobody wins."

  defp explain({:over, :draw, :fifty_move}, _you),
    do: "Fifty moves each went by with no capture or pawn move, so nobody wins."

  @spec error_text(Games.command_error()) :: String.t()
  defp error_text(:illegal_move), do: "That move is not legal."
  defp error_text(:not_your_turn), do: "It is not your turn."
  defp error_text(:not_started), do: "Waiting for your opponent to join."
  defp error_text(:game_over), do: "The game is over."
  defp error_text(:not_finished), do: "The game is not over yet."
  defp error_text(:not_a_player), do: "Spectators cannot move."
  defp error_text(:not_found), do: "This game no longer exists."

  defp seat_label(you, you), do: "You"
  defp seat_label(:spectator, color), do: color_name(color)
  defp seat_label(_you, _color), do: "Opponent"

  defp presence_text(:online), do: "Online"
  defp presence_text(:offline), do: "Offline"
  defp presence_text(:empty), do: "Not joined"

  defp color_name(:white), do: "White"
  defp color_name(:black), do: "Black"
end
