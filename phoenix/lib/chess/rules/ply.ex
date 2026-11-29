defmodule Chess.Rules.Ply do
  @moduledoc false

  alias Chess.Rules
  alias Chess.Rules.Square

  @enforce_keys [:from, :to, :piece]
  defstruct [:from, :to, :piece, captured: nil, promotion: nil, castle: nil, en_passant: false]

  @type t :: %__MODULE__{
          from: Square.t(),
          to: Square.t(),
          piece: Rules.piece(),
          captured: Rules.piece() | nil,
          promotion: Rules.piece() | nil,
          castle: Rules.side() | nil,
          en_passant: boolean()
        }
end
