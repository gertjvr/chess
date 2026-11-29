defmodule ChessWeb.Themes.Futuristic do
  @moduledoc "Neon geometric pieces on circuit-etched metal squares."

  alias ChessWeb.Themes
  alias ChessWeb.Themes.{Piece, Svg, Theme}
  alias ChessWeb.Themes.Piece.{Palette, Shape}

  @c 22.5

  @spec theme() :: Theme.t()
  def theme do
    brushed =
      Svg.noise(%{
        frequency: "0.012 0.6",
        octaves: 2,
        seed: 4,
        rgb: {235, 245, 255},
        contrast: 1.2,
        cutoff: 0.55
      })

    grime =
      Svg.noise(%{
        frequency: "0.05",
        octaves: 3,
        seed: 8,
        rgb: {0, 0, 0},
        contrast: 2,
        cutoff: 0.9
      })

    %Theme{
      id: :futuristic,
      label: "Futuristic",
      needs_legend: true,
      board_style:
        Theme.style(
          background_color: "#05070d",
          box_shadow: "0 0 0 2px rgba(0, 229, 255, 0.35), 0 0 22px rgba(0, 229, 255, 0.25)"
        ),
      light_square_style:
        Theme.style(
          background_color: "#4a5a75",
          background_image:
            "#{circuit("#00e5ff")}, #{brushed}, linear-gradient(145deg, #62728e, #3a4760)",
          background_size: "100% 100%",
          box_shadow:
            "inset 0 0 0 1px rgba(0, 229, 255, 0.5), inset 0 0 12px rgba(0, 229, 255, 0.22)"
        ),
      dark_square_style:
        Theme.style(
          background_color: "#10141f",
          background_image:
            "#{circuit("#ff3df2")}, #{grime}, linear-gradient(145deg, #1a2032, #0a0d16)",
          background_size: "100% 100%",
          box_shadow:
            "inset 0 0 0 1px rgba(255, 61, 242, 0.35), inset 0 0 12px rgba(255, 61, 242, 0.16)"
        ),
      light_notation_style: Theme.style(color: "#d6fbff", font_weight: "600"),
      dark_notation_style: Theme.style(color: "#ff9cf7", font_weight: "600"),
      target_color: "rgba(0, 240, 255, 0.45)"
    }
  end

  @spec piece_svg(Themes.color(), Themes.piece()) :: String.t()
  def piece_svg(color, piece), do: Piece.render(shape(piece), palette(color))

  defp shape(:pawn), do: %Shape{body: Svg.circle(@c, @c, 6.5), glow: Svg.circle(@c, @c, 2.2)}

  defp shape(:knight),
    do: %Shape{body: regular(3, 11.5), accent: regular(3, 5.5), glow: Svg.circle(@c, @c, 1.4)}

  defp shape(:bishop),
    do: %Shape{body: regular(4, 13), accent: regular(4, 6.5), glow: Svg.circle(@c, @c, 1.6)}

  defp shape(:rook),
    do: %Shape{
      body: regular(4, 13, :math.pi() / 4),
      accent: regular(4, 6.5, :math.pi() / 4),
      glow: Svg.circle(@c, @c, 1.8)
    }

  defp shape(:queen),
    do: %Shape{
      body: regular(8, 16, 0, 8.5),
      accent: regular(8, 6, 0, 3.2),
      glow: Svg.circle(@c, @c, 1.8)
    }

  defp shape(:king),
    do: %Shape{
      body: Svg.circle(@c, @c, 14.5),
      detail: Svg.circle(@c, @c, 9),
      accent: "M22.5 9.5 V15.5 M22.5 29.5 V35.5 M9.5 22.5 H15.5 M29.5 22.5 H35.5",
      glow: Svg.circle(@c, @c, 3.5)
    }

  defp palette(:white),
    do: %Palette{
      fill: "#e9f5ff",
      stroke: "#0a1424",
      detail: "#7890ab",
      accent: "#00c8e6",
      filter: "drop-shadow(0 0 2.5px rgba(0, 229, 255, 0.8))"
    }

  defp palette(:black),
    do: %Palette{
      fill: "#1c2030",
      stroke: "#ff3df2",
      detail: "#5a6178",
      accent: "#ff3df2",
      filter: "drop-shadow(0 0 2.5px rgba(255, 61, 242, 0.8))"
    }

  defp regular(sides, radius, rotation \\ 0, inner \\ nil) do
    count = if inner, do: sides * 2, else: sides

    points =
      Enum.map(0..(count - 1), fn i ->
        angle = rotation + i * 2 * :math.pi() / count
        r = if inner && rem(i, 2) == 1, do: inner, else: radius
        "#{Svg.fixed(@c + r * :math.sin(angle), 2)} #{Svg.fixed(@c - r * :math.cos(angle), 2)}"
      end)

    "M" <> Enum.join(points, " L") <> " Z"
  end

  defp circuit(color) do
    Svg.url(
      "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 100 100'>" <>
        "<g fill='none' stroke='#{color}' stroke-width='1.4' stroke-opacity='0.55'>" <>
        "<path d='M0 30 H30 L40 40 V60 L50 70 H70 V100'/><path d='M70 0 V18 L82 30 H100'/><path d='M40 60 H22 L14 68 V82'/>" <>
        "</g><g fill='#{color}' fill-opacity='0.8'><circle cx='14' cy='84' r='2.4'/><circle cx='70' cy='18' r='2'/><circle cx='40' cy='40' r='1.6'/></g></svg>"
    )
  end
end
