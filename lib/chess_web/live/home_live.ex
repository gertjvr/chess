defmodule ChessWeb.HomeLive do
  use ChessWeb, :live_view

  @choices [white: {"White", "♔"}, random: {"Random", "?"}, black: {"Black", "♚"}]

  def mount(_params, _session, socket) do
    {:ok, assign(socket, color: :random, failed: false, choices: @choices)}
  end

  def handle_event("pick", %{"color" => color}, socket) do
    case Enum.find(Keyword.keys(@choices), &(Atom.to_string(&1) == color)) do
      nil -> {:noreply, socket}
      picked -> {:noreply, assign(socket, :color, picked)}
    end
  end

  def handle_event("create", _params, socket) do
    case Chess.Games.open_game(socket.assigns.browser_id, socket.assigns.color) do
      {:ok, game} -> {:noreply, push_navigate(socket, to: ~p"/g/#{game.id}")}
      {:error, _} -> {:noreply, assign(socket, :failed, true)}
    end
  end

  def render(assigns) do
    ~H"""
    <Layouts.app preference={@preference} appearance_open={@appearance_open} home_link={false}>
      <div class="mx-auto flex w-full max-w-md flex-1 flex-col justify-center gap-6 pb-14">
        <div class="text-center">
          <div class="text-6xl leading-none">♞</div>
          <h1 class="mt-3 text-2xl font-semibold tracking-tight">Chess</h1>
          <p class="text-muted-foreground mt-1 text-sm">
            Start a game and send the link to a friend.
          </p>
        </div>
        <.card>
          <.card_header title="New game" description="Pick the side you want to play." />
          <.card_content>
            <div role="radiogroup" aria-label="Your color" class="grid grid-cols-3 gap-2">
              <button
                :for={{value, {label, glyph}} <- @choices}
                type="button"
                role="radio"
                aria-checked={to_string(@color == value)}
                phx-click="pick"
                phx-value-color={value}
                class={[
                  "flex flex-col items-center gap-1 rounded-lg border py-3 text-sm transition-colors outline-none focus-visible:ring-3 focus-visible:ring-ring/50",
                  if(@color == value,
                    do: "border-primary bg-primary/5 font-medium",
                    else: "hover:bg-muted"
                  )
                ]}
              >
                <span class="text-3xl leading-none">{glyph}</span>
                {label}
              </button>
            </div>
          </.card_content>
          <.card_content class="flex flex-col gap-2 border-t pt-3">
            <.button size={:lg} phx-click="create" phx-disable-with="Creating…">Create game</.button>
            <p :if={@failed} class="text-destructive text-center text-sm">
              Could not create a game. Try again.
            </p>
          </.card_content>
        </.card>
      </div>
    </Layouts.app>
    """
  end
end
