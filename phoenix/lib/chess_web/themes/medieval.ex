defmodule ChessWeb.Themes.Medieval do
  @moduledoc "Carved stone pieces on flagstones and cobbles."

  alias ChessWeb.Themes
  alias ChessWeb.Themes.{Piece, Svg, Theme}
  alias ChessWeb.Themes.Piece.{Palette, Shape}

  @plinth "M10 40 L11.5 36 L33.5 36 L35 40 Z M13 36 L14 33.5 L31 33.5 L32 36 Z"

  @spec theme() :: Theme.t()
  def theme do
    limestone_grain =
      Svg.noise(%{
        frequency: "0.35",
        octaves: 3,
        seed: 12,
        rgb: {120, 110, 92},
        contrast: 3,
        cutoff: 1.75
      })

    wear =
      Svg.noise(%{
        frequency: "0.04",
        octaves: 3,
        seed: 6,
        rgb: {255, 250, 235},
        contrast: 2.5,
        cutoff: 1.2
      })

    moss =
      Svg.noise(%{
        frequency: "0.07",
        octaves: 3,
        seed: 14,
        rgb: {78, 110, 44},
        contrast: 5,
        cutoff: 2.9
      })

    %Theme{
      id: :medieval,
      label: "Medieval",
      needs_legend: false,
      board_style: Theme.style(background_color: "#3d3a35", box_shadow: "0 0 0 3px #2c2925"),
      light_square_style:
        Theme.style(
          background_color: "#cfc4ab",
          background_image: "#{flagstones()}, #{wear}, #{limestone_grain}",
          background_size: "100% 100%, 150% 150%, 100% 100%"
        ),
      dark_square_style:
        Theme.style(
          background_color: "#5c6168",
          background_image:
            "#{moss}, #{cobbles()}, linear-gradient(150deg, rgba(255, 255, 255, 0.08), rgba(0, 0, 0, 0.2))",
          background_size: "140% 140%, 100% 100%, 100% 100%"
        ),
      light_notation_style: Theme.style(color: "#4e4535", font_weight: "600"),
      dark_notation_style: Theme.style(color: "#e6e1d4", font_weight: "600"),
      target_color: "rgba(214, 160, 40, 0.8)"
    }
  end

  @spec piece_svg(Themes.color(), Themes.piece()) :: String.t()
  def piece_svg(color, piece), do: Piece.render(shape(piece), palette(color))

  defp shape(:pawn),
    do: %Shape{
      body:
        @plinth <>
          "M20 22.5 L25 22.5 L30 33.5 L15 33.5 Z" <>
          "M19.5 19.5 L25.5 19.5 L25 22.5 L20 22.5 Z" <>
          "M17 17 Q17 9.5 22.5 9.5 Q28 9.5 28 17 Z" <>
          "M14 17 L31 17 L29.5 19.5 L15.5 19.5 Z",
      detail: "M22.5 10 L22.5 16.5",
      accent: "M17.6 28 L27.4 28"
    }

  defp shape(:rook),
    do: %Shape{
      body:
        @plinth <>
          "M13 33.5 L14.5 18 L12.5 16 L12.5 9 L16.5 9 L16.5 12 L19.5 12 L19.5 9 L25.5 9 L25.5 12 L28.5 12 L28.5 9 L32.5 9 L32.5 16 L30.5 18 L32 33.5 Z",
      detail:
        "M14.5 18 L30.5 18 M19.5 33.5 L19.5 28.5 Q22.5 24.5 25.5 28.5 L25.5 33.5 M22.5 19.5 L22.5 23",
      accent: "M12.8 14.5 L32.2 14.5"
    }

  defp shape(:knight),
    do: %Shape{
      body:
        @plinth <>
          "M14 33.5 L15.5 27 L19.5 22.5 L18.5 20.5 L13 23 L10 21.5 L9.5 18 L14.5 12.5 L16 8 L18.5 10.5 L20 7 L22.5 10 Q30 11 32.5 19 Q34 26 31.5 33.5 Z",
      detail: "M10.5 18.5 L15 13.5 L20.5 11.5 M19.5 22.5 L22.5 19.5",
      accent: "M22.5 9.8 Q26.5 4.5 31.5 6.5 M13.5 22.5 L19.5 17.5",
      glow: Svg.circle(17.5, 14.5, 1.3)
    }

  defp shape(:bishop),
    do: %Shape{
      body:
        @plinth <>
          "M18 27 L27 27 L28.5 30 L27.5 33.5 L17.5 33.5 L16.5 30 Z" <>
          "M22.5 6 Q29.5 12 29.5 20 Q29.5 25 26.5 27 L18.5 27 Q15.5 25 15.5 20 Q15.5 12 22.5 6 Z",
      detail: "M16.5 30 L28.5 30",
      accent: "M22.5 12 L22.5 22.5 M19 15.5 L26 15.5"
    }

  defp shape(:queen),
    do: %Shape{
      body:
        @plinth <>
          "M14 33.5 L16 25 L29 25 L31 33.5 Z" <>
          "M13.5 25 L11.5 13 L16.5 19 L17 10.5 L20.5 18 L22.5 8.5 L24.5 18 L28 10.5 L28.5 19 L33.5 13 L31.5 25 Z",
      detail: "M15 29.2 L30 29.2",
      accent: "M15.6 25 L29.4 25",
      glow:
        Svg.circle(11.5, 12.5, 1.5) <>
          Svg.circle(17, 10, 1.5) <>
          Svg.circle(22.5, 8, 1.5) <> Svg.circle(28, 10, 1.5) <> Svg.circle(33.5, 12.5, 1.5)
    }

  defp shape(:king),
    do: %Shape{
      body:
        @plinth <>
          "M14 33.5 L16 25 L29 25 L31 33.5 Z" <>
          "M14 25 L13 16 L17.5 19 L22.5 14.5 L27.5 19 L32 16 L31 25 Z" <>
          "M21 4 L24 4 L24 7 L27 7 L27 10 L24 10 L24 14.5 L21 14.5 L21 10 L18 10 L18 7 L21 7 Z",
      detail: "M15 29.2 L30 29.2",
      accent: "M15.6 25 L29.4 25",
      glow: Svg.circle(22.5, 21, 1.6)
    }

  defp palette(:white),
    do: %Palette{
      fill: "#f5eddb",
      stroke: "#2b2418",
      detail: "#8f99a5",
      accent: "#7c8794",
      filter: "drop-shadow(0 1.5px 1px rgba(0, 0, 0, 0.45))"
    }

  defp palette(:black),
    do: %Palette{
      fill: "#3d2d22",
      stroke: "#0e0a07",
      detail: "#8a7a6a",
      accent: "#d9a632",
      filter: "drop-shadow(0 1.5px 1px rgba(0, 0, 0, 0.5))"
    }

  defp flagstones do
    Svg.url(
      "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 100 100'>" <>
        "<g fill='none' stroke='#7d7361' stroke-opacity='0.75' stroke-width='2.4' stroke-linejoin='round'>" <>
        "<path d='M0 1 H100 M1 0 V100'/><path d='M0 56 L38 54 L63 57 M62 0 L61 30 L64 100 M61 30 L100 33'/>" <>
        "</g><g fill='#ffffff' fill-opacity='0.12'><path d='M4 4 H58 V50 L36 49 H4 Z'/></g></svg>"
    )
  end

  defp cobbles do
    Svg.url(
      "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 100 100'>" <>
        "<g fill='#ffffff' fill-opacity='0.07' stroke='#16181b' stroke-opacity='0.55' stroke-width='2.2'>" <>
        "<ellipse cx='20' cy='18' rx='17' ry='14'/><ellipse cx='60' cy='15' rx='19' ry='12'/><ellipse cx='92' cy='22' rx='11' ry='16'/>" <>
        "<ellipse cx='30' cy='52' rx='21' ry='16'/><ellipse cx='74' cy='54' rx='18' ry='17'/><ellipse cx='9' cy='84' rx='12' ry='14'/>" <>
        "<ellipse cx='46' cy='86' rx='20' ry='13'/><ellipse cx='86' cy='88' rx='14' ry='12'/></g></svg>"
    )
  end
end
