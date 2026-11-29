defmodule Chess.Rules.Square do
  @moduledoc false

  @type t :: {0..7, 0..7}

  @spec parse(String.t()) :: {:ok, t()} | :error
  def parse(<<file, rank>>) when file in ?a..?h and rank in ?1..?8,
    do: {:ok, {file - ?a, rank - ?1}}

  def parse(_name), do: :error

  @spec name(t()) :: String.t()
  def name({file, rank}), do: <<file + ?a, rank + ?1>>

  @spec shift(t(), {integer(), integer()}) :: [t()]
  def shift({file, rank}, {df, dr}) when (file + df) in 0..7 and (rank + dr) in 0..7,
    do: [{file + df, rank + dr}]

  def shift(_square, _offset), do: []
end
