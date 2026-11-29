defmodule ChessWeb.Themes.Theme do
  @moduledoc "One board theme. Every `*_style` field is an inline CSS declaration list, `\"\"` when empty."

  @enforce_keys [
    :id,
    :label,
    :needs_legend,
    :board_style,
    :light_square_style,
    :dark_square_style,
    :light_notation_style,
    :dark_notation_style,
    :target_color
  ]
  defstruct @enforce_keys

  @type t :: %__MODULE__{
          id: ChessWeb.Themes.id(),
          label: String.t(),
          needs_legend: boolean(),
          board_style: String.t(),
          light_square_style: String.t(),
          dark_square_style: String.t(),
          light_notation_style: String.t(),
          dark_notation_style: String.t(),
          target_color: String.t()
        }

  @doc "Renders `[background_color: \"#fff\"]` as `\"background-color: #fff\"`."
  @spec style([{atom(), String.t()}]) :: String.t()
  def style(declarations) do
    Enum.map_join(declarations, "; ", fn {property, value} ->
      String.replace(Atom.to_string(property), "_", "-") <> ": " <> value
    end)
  end
end
