defmodule ChessWeb.Themes.Svg do
  @spec js_number(number()) :: String.t()
  def js_number(n) when is_integer(n), do: Integer.to_string(n)
  def js_number(n) when is_float(n) and n == trunc(n), do: Integer.to_string(trunc(n))
  def js_number(n) when is_float(n), do: Float.to_string(n)

  @spec js_fixed(number(), non_neg_integer()) :: String.t()
  def js_fixed(n, decimals), do: :erlang.float_to_binary(n / 1, decimals: decimals)

  @doc "A closed circle path drawn as two arcs."
  @spec circle(number(), number(), number()) :: String.t()
  def circle(cx, cy, r) do
    "M#{js_number(cx - r)} #{js_number(cy)} a#{js_number(r)} #{js_number(r)} 0 1 0 #{js_number(2 * r)} 0 " <>
      "a#{js_number(r)} #{js_number(r)} 0 1 0 #{js_number(-2 * r)} 0 Z"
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
    [r, g, b] = Enum.map([r, g, b], &js_fixed(&1 / 255, 3))

    type =
      case Map.get(opts, :type, :fractal_noise) do
        :fractal_noise -> "fractalNoise"
        :turbulence -> "turbulence"
      end

    url(
      "<svg xmlns='http://www.w3.org/2000/svg' width='256' height='256'>" <>
        "<filter id='n' x='0' y='0' width='100%' height='100%'>" <>
        "<feTurbulence type='#{type}' baseFrequency='#{frequency}' numOctaves='#{octaves}' seed='#{seed}' stitchTiles='stitch'/>" <>
        "<feColorMatrix values='0 0 0 0 #{r} 0 0 0 0 #{g} 0 0 0 0 #{b} #{js_number(contrast)} 0 0 0 #{js_number(-cutoff)}'/>" <>
        "</filter><rect width='100%' height='100%' filter='url(#n)'/></svg>"
    )
  end

  defp encode_uri_component(string) do
    URI.encode(string, fn char ->
      char in ?a..?z or char in ?A..?Z or char in ?0..?9 or char in ~c"-_.!~*'()"
    end)
  end
end
