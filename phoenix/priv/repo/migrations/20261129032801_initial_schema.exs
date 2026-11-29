defmodule Chess.Repo.Migrations.InitialSchema do
  use Ecto.Migration

  def up do
    create table(:preferences, primary_key: false) do
      add :updated_at, :utc_datetime_usec, null: false
      add :color_mode, :text, null: false
      add :board_theme, :text, null: false
      add :browser_id, :text, null: false, primary_key: true
    end

    create table(:games, primary_key: false) do
      add :updated_at, :utc_datetime_usec, null: false
      add :inserted_at, :utc_datetime_usec, null: false
      add :version, :bigint, null: false
      add :rematch_by, :text
      add :rematch_id, :text
      add :resigned, :text
      add :moves, {:array, :text}, null: false, default: []
      add :black, :text
      add :white, :text
      add :id, :text, null: false, primary_key: true
    end
  end

  def down do
    drop table(:games)

    drop table(:preferences)
  end
end
