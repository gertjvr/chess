defmodule Chess.DataCase do
  use ExUnit.CaseTemplate

  using do
    quote do
      alias Chess.Repo

      import Ecto
      import Ecto.Changeset
      import Ecto.Query
      import Chess.DataCase
    end
  end

  setup tags do
    Chess.DataCase.setup_sandbox(tags)
    :ok
  end

  def setup_sandbox(tags) do
    pid = Ecto.Adapters.SQL.Sandbox.start_owner!(Chess.Repo, shared: not tags[:async])
    on_exit(fn -> Ecto.Adapters.SQL.Sandbox.stop_owner(pid) end)
  end
end
