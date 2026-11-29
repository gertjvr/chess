defmodule ChessWeb.Appearance do
  @moduledoc """
  The Appearance menu in every page header. `on_mount` loads this browser's preference
  and attaches one event hook, so each LiveView gets the menu without handling its events.
  """

  use ChessWeb, :html

  import Phoenix.LiveView, only: [attach_hook: 4]

  alias Chess.Appearance
  alias Chess.Appearance.Preference
  alias ChessWeb.Themes

  @color_mode_options [
    light: {"Light", "hero-sun"},
    dark: {"Dark", "hero-moon"},
    system: {"System", "hero-computer-desktop"}
  ]
  @legend [
    king: "King",
    queen: "Queen",
    rook: "Rook",
    bishop: "Bishop",
    knight: "Knight",
    pawn: "Pawn"
  ]
  @swatch_squares for i <- 0..15, do: rem(div(i, 4) + i, 2) == 0

  def on_mount(:default, _params, %{"browser_id" => browser_id}, socket) do
    socket =
      socket
      |> assign(
        browser_id: browser_id,
        preference: Appearance.for_browser(browser_id),
        appearance_open: false
      )
      |> attach_hook(:appearance, :handle_event, &handle_event/3)

    {:cont, socket}
  end

  defp handle_event("appearance:toggle", _params, socket),
    do: {:halt, assign(socket, :appearance_open, not socket.assigns.appearance_open)}

  defp handle_event("appearance:close", _params, socket),
    do: {:halt, assign(socket, :appearance_open, false)}

  defp handle_event("appearance:set", %{"field" => field, "choice" => value}, socket)
       when field in ["color_mode", "board_theme"] do
    case Appearance.change(socket.assigns.preference, %{String.to_existing_atom(field) => value}) do
      {:ok, preference} -> {:halt, assign(socket, :preference, preference)}
      {:error, _invalid} -> {:halt, socket}
    end
  end

  defp handle_event(_event, _params, socket), do: {:cont, socket}

  attr :preference, Preference, required: true
  attr :open, :boolean, required: true

  def menu(assigns) do
    assigns =
      assign(assigns,
        color_modes: @color_mode_options,
        theme: Themes.get(assigns.preference.board_theme),
        themes: Enum.map(Themes.ids(), &Themes.get/1)
      )

    ~H"""
    <div class="relative" phx-click-away={@open && "appearance:close"}>
      <.button
        variant={:ghost}
        size={:icon}
        aria-label="Appearance"
        aria-expanded={to_string(@open)}
        phx-click="appearance:toggle"
      >
        <.icon name="hero-swatch" />
      </.button>
      <div
        :if={@open}
        phx-window-keydown="appearance:close"
        phx-key="Escape"
        class="bg-popover text-popover-foreground ring-foreground/10 absolute top-10 right-0 z-50 flex w-72 flex-col gap-4 rounded-lg p-3 shadow-md ring-1"
      >
        <section class="flex flex-col gap-2">
          <h2 id="color-mode-label" class="text-muted-foreground text-xs font-medium">Color mode</h2>
          <div
            role="radiogroup"
            aria-labelledby="color-mode-label"
            class="bg-muted grid grid-cols-3 gap-1 rounded-lg p-1"
          >
            <button
              :for={{value, {label, icon}} <- @color_modes}
              type="button"
              role="radio"
              aria-checked={to_string(@preference.color_mode == value)}
              phx-click="appearance:set"
              phx-value-field="color_mode"
              phx-value-choice={value}
              class={[
                "flex h-8 items-center justify-center gap-1.5 rounded-md text-xs transition-colors outline-none focus-visible:ring-3 focus-visible:ring-ring/50 [&_.hero]:size-3.5",
                if(@preference.color_mode == value,
                  do: "bg-background text-foreground font-medium shadow-sm",
                  else: "text-muted-foreground hover:text-foreground"
                )
              ]}
            >
              <.icon name={icon} /> {label}
            </button>
          </div>
        </section>
        <section class="flex flex-col gap-2">
          <h2 id="board-theme-label" class="text-muted-foreground text-xs font-medium">
            Board theme
          </h2>
          <div role="radiogroup" aria-labelledby="board-theme-label" class="grid grid-cols-4 gap-1.5">
            <button
              :for={theme <- @themes}
              type="button"
              role="radio"
              aria-checked={to_string(@preference.board_theme == theme.id)}
              phx-click="appearance:set"
              phx-value-field="board_theme"
              phx-value-choice={theme.id}
              class={[
                "hover:bg-muted flex flex-col items-center gap-1.5 rounded-md p-1 text-xs transition-colors outline-none focus-visible:ring-3 focus-visible:ring-ring/50",
                @preference.board_theme == theme.id && "ring-primary font-medium ring-2"
              ]}
            >
              <.swatch theme={theme} /> {theme.label}
            </button>
          </div>
          <ul
            :if={@theme.needs_legend}
            aria-label={"#{@theme.label} piece key"}
            class="bg-muted grid grid-cols-6 gap-1 rounded-lg p-1.5"
          >
            <li
              :for={{piece, name} <- legend()}
              class="text-muted-foreground flex flex-col items-center gap-0.5 text-[0.65rem]"
            >
              <span aria-hidden="true" class="size-7 rounded p-0.5" style={@theme.dark_square_style}>
                {raw(Themes.piece_svg(@theme.id, :white, piece))}
              </span>
              {name}
            </li>
          </ul>
        </section>
      </div>
    </div>
    """
  end

  attr :theme, Themes.Theme, required: true

  defp swatch(assigns) do
    assigns = assign(assigns, :squares, @swatch_squares)

    ~H"""
    <span
      aria-hidden="true"
      class="relative grid aspect-square w-full grid-cols-4 overflow-hidden rounded"
      style={@theme.board_style}
    >
      <span
        :for={light <- @squares}
        style={if light, do: @theme.light_square_style, else: @theme.dark_square_style}
      />
      <span class="absolute inset-[18%]">{raw(Themes.piece_svg(@theme.id, :white, :knight))}</span>
    </span>
    """
  end

  defp legend, do: @legend
end
