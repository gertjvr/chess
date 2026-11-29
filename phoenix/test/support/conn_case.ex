defmodule ChessWeb.ConnCase do
  use ExUnit.CaseTemplate

  using do
    quote do
      @endpoint ChessWeb.Endpoint

      use ChessWeb, :verified_routes

      import Plug.Conn
      import Phoenix.ConnTest
      import ChessWeb.ConnCase
    end
  end

  setup tags do
    Chess.DataCase.setup_sandbox(tags)
    {:ok, conn: Phoenix.ConnTest.build_conn()}
  end
end
