defmodule Chess.Appearance.Preference do
  @moduledoc false

  use Ash.Resource,
    otp_app: :chess,
    domain: Chess.Appearance,
    data_layer: AshSqlite.DataLayer

  @board_themes [:classic, :futuristic, :caveman, :medieval]
  @color_modes [:system, :light, :dark]

  sqlite do
    table "preferences"
    repo Chess.Repo
  end

  actions do
    defaults [:read]

    create :save do
      argument :browser_id, :string, allow_nil?: false
      accept [:board_theme, :color_mode]
      upsert? true
      upsert_fields [:board_theme, :color_mode]
      change set_attribute(:browser_id, arg(:browser_id))
    end
  end

  attributes do
    attribute :browser_id, :string, primary_key?: true, allow_nil?: false, public?: true

    attribute :board_theme, :atom,
      allow_nil?: false,
      default: :classic,
      public?: true,
      constraints: [one_of: @board_themes]

    attribute :color_mode, :atom,
      allow_nil?: false,
      default: :system,
      public?: true,
      constraints: [one_of: @color_modes]

    update_timestamp :updated_at
  end

  def board_themes, do: @board_themes
  def color_modes, do: @color_modes
end
