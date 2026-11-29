defmodule ChessWeb.Layouts do
  @moduledoc "The root document and the page shell every LiveView renders inside."

  use ChessWeb, :html

  alias Chess.Appearance.Preference

  embed_templates "layouts/*"

  attr :preference, Preference, required: true
  attr :appearance_open, :boolean, required: true
  attr :home_link, :boolean, default: true
  slot :inner_block, required: true

  def app(assigns) do
    ~H"""
    <div class={["bg-background text-foreground min-h-svh", @preference.color_mode]}>
      <div class="mx-auto flex min-h-svh max-w-6xl flex-col px-4 pb-6">
        <header class={[
          "flex h-14 items-center",
          if(@home_link, do: "justify-between", else: "justify-end")
        ]}>
          <.link :if={@home_link} navigate={~p"/"} class="flex items-center gap-2 font-semibold">
            <span class="text-2xl leading-none">♞</span> Chess
          </.link>
          <div class="flex items-center gap-2">
            <.badge
              variant={:outline}
              class="text-muted-foreground"
              hidden
              phx-disconnected={JS.remove_attribute("hidden")}
              phx-connected={JS.set_attribute({"hidden", ""})}
            >
              <.icon name="hero-signal-slash" /> Reconnecting…
            </.badge>
            <ChessWeb.Appearance.menu preference={@preference} open={@appearance_open} />
          </div>
        </header>
        <main class="flex flex-1 flex-col">{render_slot(@inner_block)}</main>
      </div>
    </div>
    """
  end
end
