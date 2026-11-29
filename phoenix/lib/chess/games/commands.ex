defmodule Chess.Games.Commands do
  @moduledoc """
  Ash changes for the game actions. Each one reads the action's arguments, asks
  `Chess.Games.Match` for a verdict, and turns it into attribute changes or a `Refused` error.
  """

  alias Ash.Changeset
  alias Chess.Games.{Game, Match, Refused}

  @spec seat_creator(Changeset.t(), map) :: Changeset.t()
  def seat_creator(changeset, _context) do
    seat =
      case Changeset.get_argument(changeset, :color) do
        :random -> Enum.random([:white, :black])
        color -> color
      end

    Changeset.force_change_attribute(changeset, seat, Changeset.get_argument(changeset, :player))
  end

  @spec join(Changeset.t(), map) :: Changeset.t()
  def join(%Changeset{data: %Game{} = game} = changeset, _context) do
    player = Changeset.get_argument(changeset, :player)

    case Match.seat_open_for(game, player) do
      {:ok, seat} -> Changeset.force_change_attribute(changeset, seat, player)
      :none -> changeset
    end
  end

  @spec move(Changeset.t(), map) :: Changeset.t()
  def move(%Changeset{data: %Game{} = game} = changeset, _context) do
    input = %{
      from: Changeset.get_argument(changeset, :from),
      to: Changeset.get_argument(changeset, :to),
      promotion: Changeset.get_argument(changeset, :promotion)
    }

    case Match.move(game, Changeset.get_argument(changeset, :player), input) do
      {:ok, moves} -> Changeset.force_change_attribute(changeset, :moves, moves)
      {:error, code} -> refuse(changeset, code)
    end
  end

  @spec resign(Changeset.t(), map) :: Changeset.t()
  def resign(%Changeset{data: %Game{} = game} = changeset, _context) do
    case Match.resign(game, Changeset.get_argument(changeset, :player)) do
      {:ok, color} -> Changeset.force_change_attribute(changeset, :resigned, color)
      {:error, code} -> refuse(changeset, code)
    end
  end

  @spec rematch(Changeset.t(), map) :: Changeset.t()
  def rematch(%Changeset{data: %Game{rematch_id: linked}} = changeset, _context)
      when is_binary(linked),
      do: changeset

  def rematch(%Changeset{data: %Game{} = game} = changeset, _context) do
    case Match.plan_rematch(game, Changeset.get_argument(changeset, :player)) do
      {:ok, plan} -> Changeset.before_action(changeset, &link_rematch(&1, plan))
      {:error, code} -> refuse(changeset, code)
    end
  end

  defp link_rematch(changeset, %{by: by, white: white, black: black}) do
    next = Chess.Games.open_rematch!(white, black)

    Changeset.force_change_attributes(changeset, %{rematch_id: next.id, rematch_by: by})
  end

  defp refuse(changeset, code), do: Changeset.add_error(changeset, Refused.exception(code: code))
end
