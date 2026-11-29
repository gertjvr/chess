defmodule ChessWeb.CoreComponents do
  @moduledoc "Buttons, cards, badges and icons in the look of the TypeScript app's shadcn components."

  use Phoenix.Component

  @button_variants %{
    default: "bg-primary text-primary-foreground hover:bg-primary/80",
    outline: "border-border bg-background hover:bg-muted",
    ghost: "hover:bg-muted",
    destructive: "bg-destructive/10 text-destructive hover:bg-destructive/20"
  }

  @button_sizes %{default: "h-8 px-2.5", lg: "h-9 px-2.5", icon: "size-8"}

  attr :variant, :atom, default: :default, values: Map.keys(@button_variants)
  attr :size, :atom, default: :default, values: Map.keys(@button_sizes)
  attr :class, :any, default: nil
  attr :rest, :global, include: ~w(disabled type name value)
  slot :inner_block, required: true

  def button(assigns) do
    assigns =
      assign(assigns,
        variant_class: Map.fetch!(@button_variants, assigns.variant),
        size_class: Map.fetch!(@button_sizes, assigns.size)
      )

    ~H"""
    <button
      type="button"
      class={[
        "inline-flex shrink-0 items-center justify-center gap-1.5 rounded-lg border border-transparent text-sm font-medium whitespace-nowrap transition-all outline-none select-none",
        "focus-visible:ring-3 focus-visible:ring-ring/50 active:translate-y-px disabled:pointer-events-none disabled:opacity-50",
        "phx-click-loading:opacity-70 [&_.hero]:size-4",
        @variant_class,
        @size_class,
        @class
      ]}
      {@rest}
    >
      {render_slot(@inner_block)}
    </button>
    """
  end

  attr :size, :atom, default: :default, values: [:default, :sm]
  attr :class, :any, default: nil
  attr :rest, :global
  slot :inner_block, required: true

  def card(assigns) do
    ~H"""
    <div
      class={[
        "bg-card text-card-foreground ring-foreground/10 flex flex-col overflow-hidden rounded-xl ring-1",
        if(@size == :sm,
          do: "gap-3 py-3 [--pad:--spacing(3)]",
          else: "gap-4 py-4 [--pad:--spacing(4)]"
        ),
        @class
      ]}
      {@rest}
    >
      {render_slot(@inner_block)}
    </div>
    """
  end

  attr :title, :string, required: true
  attr :title_class, :any, default: "text-base"
  attr :description, :string, default: nil

  def card_header(assigns) do
    ~H"""
    <div class="flex flex-col gap-1 px-(--pad)">
      <div class={["leading-snug font-medium", @title_class]}>{@title}</div>
      <p :if={@description} class="text-muted-foreground text-sm">{@description}</p>
    </div>
    """
  end

  attr :class, :any, default: nil
  slot :inner_block, required: true

  def card_content(assigns) do
    ~H"""
    <div class={["px-(--pad)", @class]}>{render_slot(@inner_block)}</div>
    """
  end

  attr :variant, :atom, default: :secondary, values: [:secondary, :outline]
  attr :class, :any, default: nil
  attr :rest, :global
  slot :inner_block, required: true

  def badge(assigns) do
    ~H"""
    <span
      class={[
        "inline-flex h-5 items-center gap-1 rounded-4xl border px-2 py-0.5 text-xs font-medium whitespace-nowrap [&_.hero]:size-3",
        if(@variant == :secondary,
          do: "bg-secondary text-secondary-foreground border-transparent",
          else: "border-border"
        ),
        @class
      ]}
      {@rest}
    >
      {render_slot(@inner_block)}
    </span>
    """
  end

  attr :name, :string, required: true
  attr :class, :any, default: nil

  def icon(%{name: "hero-" <> _} = assigns) do
    ~H"""
    <span aria-hidden="true" class={["hero", @name, @class]} />
    """
  end
end
