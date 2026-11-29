defmodule Chess.Games.Refused do
  @moduledoc "A game action the rules do not allow. `code` is a `Chess.Games.Match.error()`."

  use Splode.Error, fields: [:code], class: :invalid

  @type t :: %__MODULE__{code: Chess.Games.Match.error()}

  def message(%__MODULE__{code: code}), do: "refused: #{code}"
end
