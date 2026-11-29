defmodule Chess.Games.Game do
  @moduledoc """
  One game. It stores facts only: who holds each seat, the moves in UCI, who resigned,
  and the rematch it links to. `Chess.Games.Match` derives everything else.
  """

  use Ash.Resource,
    otp_app: :chess,
    domain: Chess.Games,
    data_layer: AshSqlite.DataLayer,
    notifiers: [Ash.Notifier.PubSub]

  alias Chess.Games.Commands

  @ttl_days 3

  sqlite do
    table "games"
    repo Chess.Repo
  end

  actions do
    defaults [:read]

    create :open do
      argument :player, :string, allow_nil?: false, sensitive?: true
      argument :color, :atom, allow_nil?: false, constraints: [one_of: [:white, :black, :random]]
      change &Commands.seat_creator/2
    end

    create :rematch_of do
      accept [:white, :black]
    end

    update :join do
      require_atomic? false
      argument :player, :string, allow_nil?: false, sensitive?: true
      change optimistic_lock(:version)
      change &Commands.join/2
    end

    update :move do
      require_atomic? false
      argument :player, :string, allow_nil?: false, sensitive?: true
      argument :from, :string, allow_nil?: false, constraints: [match: ~r/^[a-h][1-8]$/]
      argument :to, :string, allow_nil?: false, constraints: [match: ~r/^[a-h][1-8]$/]
      argument :promotion, :atom, constraints: [one_of: [:queen, :rook, :bishop, :knight]]
      change optimistic_lock(:version)
      change &Commands.move/2
    end

    update :resign do
      require_atomic? false
      argument :player, :string, allow_nil?: false, sensitive?: true
      change optimistic_lock(:version)
      change &Commands.resign/2
    end

    update :rematch do
      require_atomic? false
      argument :player, :string, allow_nil?: false, sensitive?: true
      change optimistic_lock(:version)
      change &Commands.rematch/2
    end

    destroy :expire do
      primary? true
    end

    read :stale do
      filter expr(updated_at < ago(@ttl_days, :day))
    end
  end

  pub_sub do
    module ChessWeb.Endpoint
    prefix "game"
    publish_all :update, [:id], event: "updated"
    publish_all :destroy, [:id], event: "destroyed"
  end

  attributes do
    attribute :id, :string do
      primary_key? true
      allow_nil? false
      writable? false
      default &Chess.Games.Id.generate/0
      public? true
    end

    attribute :white, :string, sensitive?: true
    attribute :black, :string, sensitive?: true
    attribute :moves, {:array, :string}, allow_nil?: false, default: [], public?: true
    attribute :resigned, :atom, constraints: [one_of: [:white, :black]], public?: true
    attribute :rematch_id, :string, public?: true
    attribute :rematch_by, :atom, constraints: [one_of: [:white, :black]], public?: true
    attribute :version, :integer, allow_nil?: false, default: 1

    create_timestamp :inserted_at
    update_timestamp :updated_at
  end
end
