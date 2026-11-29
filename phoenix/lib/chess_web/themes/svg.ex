defmodule ChessWeb.Themes.Svg do
  @moduledoc """
  SVG string building shared by the drawn themes. Numbers print the way
  JavaScript template literals and `toFixed` print them, so the markup stays
  byte-identical to the React version it was ported from.
  """

  @spec number(number()) :: String.t()
  def number(n) when is_integer(n), do: Integer.to_string(n)
  def number(n) when is_float(n) and n == trunc(n), do: Integer.to_string(trunc(n))
  def number(n) when is_float(n), do: Float.to_string(n)

  @spec fixed(number(), non_neg_integer()) :: String.t()
  def fixed(n, decimals), do: :erlang.float_to_binary(n / 1, decimals: decimals)

  @doc "A closed circle path drawn as two arcs."
  @spec circle(number(), number(), number()) :: String.t()
  def circle(cx, cy, r) do
    "M#{number(cx - r)} #{number(cy)} a#{number(r)} #{number(r)} 0 1 0 #{number(2 * r)} 0 " <>
      "a#{number(r)} #{number(r)} 0 1 0 #{number(-2 * r)} 0 Z"
  end

  @spec url(String.t()) :: String.t()
  def url(svg), do: ~s|url("data:image/svg+xml,#{encode_uri_component(svg)}")|

  @type noise :: %{
          required(:frequency) => String.t(),
          required(:rgb) => {0..255, 0..255, 0..255},
          required(:contrast) => number(),
          required(:cutoff) => number(),
          optional(:octaves) => pos_integer(),
          optional(:seed) => integer(),
          optional(:type) => :fractal_noise | :turbulence
        }

  @doc "A tiling `feTurbulence` texture as a CSS `url(...)`."
  @spec noise(noise) :: String.t()
  def noise(%{frequency: frequency, rgb: {r, g, b}, contrast: contrast, cutoff: cutoff} = opts) do
    octaves = Map.get(opts, :octaves, 3)
    seed = Map.get(opts, :seed, 1)
    [r, g, b] = Enum.map([r, g, b], &fixed(&1 / 255, 3))

    type =
      case Map.get(opts, :type, :fractal_noise) do
        :fractal_noise -> "fractalNoise"
        :turbulence -> "turbulence"
      end

    url(
      "<svg xmlns='http://www.w3.org/2000/svg' width='256' height='256'>" <>
        "<filter id='n' x='0' y='0' width='100%' height='100%'>" <>
        "<feTurbulence type='#{type}' baseFrequency='#{frequency}' numOctaves='#{octaves}' seed='#{seed}' stitchTiles='stitch'/>" <>
        "<feColorMatrix values='0 0 0 0 #{r} 0 0 0 0 #{g} 0 0 0 0 #{b} #{number(contrast)} 0 0 0 #{number(-cutoff)}'/>" <>
        "</filter><rect width='100%' height='100%' filter='url(#n)'/></svg>"
    )
  end

  defp encode_uri_component(string) do
    URI.encode(string, fn char ->
      char in ?a..?z or char in ?A..?Z or char in ?0..?9 or char in ~c"-_.!~*'()"
    end)
  end
end
