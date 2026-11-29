defmodule ChessWeb.Themes.Piece do
  @moduledoc "Renders a drawn piece from its outline paths and a per-colour palette."

  defmodule Shape do
    @moduledoc false
    @enforce_keys [:body]
    defstruct body: nil, detail: nil, accent: nil, glow: nil

    @type t :: %__MODULE__{
            body: String.t(),
            detail: String.t() | nil,
            accent: String.t() | nil,
            glow: String.t() | nil
          }
  end

  defmodule Palette do
    @moduledoc false
    @enforce_keys [:fill, :stroke, :detail, :accent, :filter]
    defstruct @enforce_keys

    @type t :: %__MODULE__{
            fill: String.t(),
            stroke: String.t(),
            detail: String.t(),
            accent: String.t(),
            filter: String.t()
          }
  end

  @spec render(Shape.t(), Palette.t()) :: String.t()
  def render(%Shape{} = shape, %Palette{} = palette) do
    paths = [
      path(shape.body, ~s|fill="#{palette.fill}" stroke="#{palette.stroke}" stroke-width="1.5"|),
      path(shape.detail, ~s|fill="none" stroke="#{palette.detail}" stroke-width="1"|),
      path(shape.accent, ~s|fill="none" stroke="#{palette.accent}" stroke-width="1.6"|),
      path(shape.glow, ~s|fill="#{palette.accent}"|)
    ]

    ~s|<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 45 45" width="100%" height="100%" | <>
      ~s|style="filter: #{palette.filter}" stroke-linecap="round" stroke-linejoin="round">| <>
      IO.iodata_to_binary(paths) <> "</svg>"
  end

  defp path(nil, _paint), do: []
  defp path(d, paint), do: [~s|<path d="#{d}" |, paint, "/>"]
end
