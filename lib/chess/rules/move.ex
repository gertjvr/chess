defmodule Chess.Rules.Move do
  @moduledoc "A legal or played move, with squares named as at the public boundary (\"e4\")."

  alias Chess.Rules

  @enforce_keys [:from, :to, :color, :piece, :san]
  defstruct [
    :from,
    :to,
    :color,
    :piece,
    :san,
    captured: nil,
    promotion: nil,
    castle: nil,
    en_passant: false
  ]

  @type t :: %__MODULE__{
          from: Rules.square(),
          to: Rules.square(),
          color: Rules.color(),
          piece: Rules.piece(),
          san: String.t(),
          captured: Rules.piece() | nil,
          promotion: Rules.piece() | nil,
          castle: Rules.side() | nil,
          en_passant: boolean()
        }
end
