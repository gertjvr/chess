defmodule ChessWeb.ThemesTest do
  use ExUnit.Case, async: true

  alias ChessWeb.Themes

  Mix.ensure_application!(:xmerl)
  require Record
  @xmerl "xmerl/include/xmerl.hrl"
  Record.defrecordp(:xml_element, :xmlElement, Record.extract(:xmlElement, from_lib: @xmerl))

  Record.defrecordp(
    :xml_attribute,
    :xmlAttribute,
    Record.extract(:xmlAttribute, from_lib: @xmerl)
  )

  @colors [:white, :black]
  @pieces [:pawn, :knight, :bishop, :rook, :queen, :king]

  test "themes are listed in menu order" do
    assert Themes.ids() == [:classic, :futuristic, :caveman, :medieval]
  end

  for id <- [:classic, :futuristic, :caveman, :medieval] do
    test "#{id} renders all 12 pieces as well-formed SVG that fills its box" do
      for color <- @colors, piece <- @pieces do
        svg = Themes.piece_svg(unquote(id), color, piece)
        assert String.starts_with?(svg, "<svg"), "#{color} #{piece}"

        {root, []} = :xmerl_scan.string(String.to_charlist(svg), quiet: true)
        assert xml_element(root, :name) == :svg

        attributes =
          Map.new(
            xml_element(root, :attributes),
            &{xml_attribute(&1, :name), xml_attribute(&1, :value)}
          )

        assert %{width: ~c"100%", height: ~c"100%"} = attributes
      end
    end

    test "#{id} keeps each square colour as a plain background-color declaration" do
      theme = Themes.get(unquote(id))
      assert theme.id == unquote(id)
      assert theme.light_square_style =~ ~r/(^|; )background-color: [^;]+/
      assert theme.dark_square_style =~ ~r/(^|; )background-color: [^;]+/
    end
  end

  test "white and black pieces differ" do
    for id <- Themes.ids(), piece <- @pieces do
      refute Themes.piece_svg(id, :white, piece) == Themes.piece_svg(id, :black, piece)
    end
  end

  test "classic squares use react-chessboard's default colours" do
    classic = Themes.get(:classic)
    assert classic.light_square_style == "background-color: #F0D9B5"
    assert classic.dark_square_style == "background-color: #B58863"
    assert classic.board_style == ""
  end
end
