defmodule Chess.Games.Id do
  @alphabet ~c"abcdefghijkmnopqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789"
  @length 10

  @spec generate() :: String.t()
  def generate do
    for <<byte <- :crypto.strong_rand_bytes(@length)>>, into: "" do
      <<Enum.at(@alphabet, rem(byte, length(@alphabet)))>>
    end
  end
end
