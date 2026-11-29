defmodule Chess.Games do
  @moduledoc "Games between two players, watched by anyone with the link."

  use Ash.Domain, otp_app: :chess

  alias Chess.Games.{Game, Refused}

  resources do
    resource Game do
      define :open_game, action: :open, args: [:player, :color]
      define :open_rematch, action: :rematch_of, args: [:white, :black]
      define :get_game, action: :read, get_by: [:id], not_found_error?: false
      define :join_game, action: :join, args: [:player]
      define :move_piece, action: :move, args: [:player, :from, :to, {:optional, :promotion}]
      define :resign_game, action: :resign, args: [:player]
      define :request_rematch, action: :rematch, args: [:player]
      define :list_stale_games, action: :stale
    end
  end

  @type command_error :: Chess.Games.Match.error() | :not_found

  @doc """
  Runs an update against the latest copy of a game. When another player's update lands
  first, the optimistic lock rejects this one, so it reloads and tries again.
  """
  @spec command(String.t(), (Game.t() -> {:ok, Game.t()} | {:error, term})) ::
          {:ok, Game.t()} | {:error, command_error}
  def command(id, update, attempts \\ 3) do
    with {:ok, %Game{} = game} <- get_game(id),
         {:ok, %Game{} = updated} <- update.(game) do
      {:ok, updated}
    else
      {:ok, nil} -> {:error, :not_found}
      {:error, error} -> classify(error, fn -> command(id, update, attempts - 1) end, attempts)
    end
  end

  defp classify(%Ash.Error.Invalid{errors: errors}, retry, attempts) do
    cond do
      code = Enum.find_value(errors, &refused_code/1) ->
        {:error, code}

      attempts > 1 and Enum.any?(errors, &match?(%Ash.Error.Changes.StaleRecord{}, &1)) ->
        retry.()

      true ->
        raise Ash.Error.to_error_class(errors)
    end
  end

  defp classify(error, _retry, _attempts), do: raise(Ash.Error.to_error_class(error))

  defp refused_code(%Refused{code: code}), do: code
  defp refused_code(_), do: nil
end
