defmodule Chess.Rules.Game do
  @moduledoc "A position reached by replaying moves. Read and advance it through `Chess.Rules`."

  alias Chess.Rules.{Move, Position}

  @enforce_keys [:position, :moves_newest_first, :repetitions]
  defstruct @enforce_keys

  @type t :: %__MODULE__{
          position: Position.t(),
          moves_newest_first: [Move.t()],
          repetitions: %{Position.repetition_key() => pos_integer()}
        }
end
