defmodule ChessWeb.Board do
  @moduledoc """
  The board, rendered on the server. Squares carry `data-square`; clicking one sends a
  `square` event. Selection lives in the LiveView, so this component only draws it.
  """

  use ChessWeb, :html

  alias Chess.Rules
  alias ChessWeb.Themes

  @type selection ::
          :idle | {:selected, Rules.square()} | {:promoting, Rules.square(), Rules.square()}

  @files ~w(a b c d e f g h)
  @last_move "background-color: rgba(255, 214, 10, 0.4)"
  @selected "background-color: rgba(255, 214, 10, 0.6)"
  @check "background: radial-gradient(circle, rgba(239, 68, 68, 0.85) 25%, rgba(239, 68, 68, 0) 75%)"
  @promotions [queen: "queen", rook: "rook", bishop: "bishop", knight: "knight"]

  attr :position, Rules.Game, required: true
  attr :orientation, :atom, required: true, values: [:white, :black]
  attr :theme, Themes.Theme, required: true
  attr :selection, :any, required: true
  attr :you, :atom, required: true, values: [:white, :black, :spectator]
  attr :interactive, :boolean, required: true

  def board(assigns) do
    %{position: position, theme: theme} = assigns
    targets = targets(position, assigns.selection, assigns.interactive)

    assigns =
      assign(assigns,
        squares: squares(assigns.orientation),
        pieces: Rules.board(position),
        targets: Map.new(targets, &{&1.to, if(&1.captured, do: :capture, else: :quiet)}),
        marks: marks(position, assigns.selection, targets, theme.target_color),
        promotions: @promotions
      )

    ~H"""
    <div class="relative w-full touch-manipulation select-none">
      <div
        class="grid aspect-square w-full grid-cols-8 overflow-hidden rounded-lg"
        style={@theme.board_style}
      >
        <div
          :for={{square, light?, file_label, rank_label} <- @squares}
          data-square={square}
          phx-click="square"
          phx-value-square={square}
          class="relative"
          style={if light?, do: @theme.light_square_style, else: @theme.dark_square_style}
        >
          <div class="absolute inset-0" data-move-target={@targets[square]} style={@marks[square]}>
          </div>
          <div :if={@pieces[square]} class="absolute inset-0">
            {piece(@theme.id, @pieces[square])}
          </div>
          <span
            :if={rank_label}
            class="pointer-events-none absolute top-0.5 left-1 text-[0.65rem] leading-none"
            style={if light?, do: @theme.light_notation_style, else: @theme.dark_notation_style}
          >
            {rank_label}
          </span>
          <span
            :if={file_label}
            class="pointer-events-none absolute right-1 bottom-0.5 text-[0.65rem] leading-none"
            style={if light?, do: @theme.light_notation_style, else: @theme.dark_notation_style}
          >
            {file_label}
          </span>
        </div>
      </div>
      <div
        :if={match?({:promoting, _, _}, @selection) and @you != :spectator}
        class="absolute inset-0 z-10 flex items-center justify-center rounded-lg bg-black/40 backdrop-blur-[2px]"
        phx-click="cancel_promotion"
      >
        <div
          role="dialog"
          aria-label="Choose promotion piece"
          class="bg-popover flex gap-1 rounded-xl p-2 shadow-xl"
        >
          <button
            :for={{piece, name} <- @promotions}
            type="button"
            aria-label={"Promote to #{name}"}
            class="hover:bg-muted size-16 rounded-lg p-1 outline-none focus-visible:ring-3 focus-visible:ring-ring/50 sm:size-20"
            phx-click="promote"
            phx-value-piece={piece}
          >
            {raw(Themes.piece_svg(@theme.id, @you, piece))}
          </button>
        </div>
      </div>
    </div>
    """
  end

  defp squares(orientation) do
    {ranks, files} =
      case orientation do
        :white -> {8..1//-1, @files}
        :black -> {1..8, Enum.reverse(@files)}
      end

    bottom_rank = Enum.at(Enum.to_list(ranks), -1)

    for rank <- ranks, {file, column} <- Enum.with_index(files) do
      file_index = Enum.find_index(@files, &(&1 == file))

      {file <> Integer.to_string(rank), rem(file_index + rank, 2) == 0,
       if(rank == bottom_rank, do: file), if(column == 0, do: Integer.to_string(rank))}
    end
  end

  defp piece(theme_id, {color, piece}), do: raw(Themes.piece_svg(theme_id, color, piece))

  defp targets(position, {:selected, square}, true), do: Rules.legal_moves(position, square)
  defp targets(_position, _selection, _interactive), do: []

  defp marks(position, selection, targets, target_color) do
    marks =
      case Rules.last_move(position) do
        nil -> %{}
        move -> %{move.from => @last_move, move.to => @last_move}
      end

    marks =
      if Rules.in_check?(position),
        do: Map.put(marks, Rules.king_square(position, Rules.turn(position)), @check),
        else: marks

    marks =
      case selection do
        {:selected, square} -> Map.put(marks, square, @selected)
        _ -> marks
      end

    Enum.reduce(targets, marks, fn move, marks ->
      Map.put(marks, move.to, target_style(move.captured, target_color))
    end)
  end

  defp target_style(nil, color),
    do: "background: radial-gradient(circle, #{color} 22%, transparent 24%)"

  defp target_style(_captured, color),
    do: "background: radial-gradient(circle, transparent 56%, #{color} 58%)"
end
