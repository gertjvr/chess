defmodule Chess.Repo do
  use AshSqlite.Repo,
    otp_app: :chess

  # Let Ash wrap write actions in a transaction, so a multi-step action
  # rolls back as a unit. Requires a non-zero `busy_timeout`, which the
  # driver sets by default.
  @impl true
  def write_transactions?, do: true

  @impl true
  def min_sqlite_version, do: %Version{major: 3, minor: 45, patch: 0}
end
