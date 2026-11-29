defmodule Chess.Games.Refused do
  use Splode.Error, fields: [:code], class: :invalid

  @type t :: %__MODULE__{code: Chess.Games.Match.error()}

  def message(%__MODULE__{code: code}), do: "refused: #{code}"
end
