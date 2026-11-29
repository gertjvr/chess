defmodule Chess.Games.Sweeper do
  @moduledoc "Deletes games with no activity for three days, once an hour."

  use GenServer

  @every :timer.hours(1)

  def start_link(opts), do: GenServer.start_link(__MODULE__, opts, name: __MODULE__)

  @spec sweep() :: non_neg_integer
  def sweep do
    stale = Chess.Games.list_stale_games!()
    Enum.each(stale, &Ash.destroy!/1)
    length(stale)
  end

  @impl true
  def init(_opts) do
    schedule()
    {:ok, nil}
  end

  @impl true
  def handle_info(:sweep, state) do
    sweep()
    schedule()
    {:noreply, state}
  end

  defp schedule, do: Process.send_after(self(), :sweep, @every)
end
