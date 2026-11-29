import Config

config :ash,
  policies: [show_policy_breakdowns?: true],
  keyset_signing_secret: "5+MZki2fOwPSRyLmGRoBz5toHGQ8AFUJp8xgYRICDMY",
  disable_async?: true

config :chess, Chess.Repo,
  database: Path.expand("../chess_test.db", __DIR__),
  pool_size: 5,
  pool: Ecto.Adapters.SQL.Sandbox

config :chess, ChessWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "zw4cM5F18i6lAfuXMPcOdlvcR6q212LLquYd9cEU9xhV/sztFTFlj9BgALuvcIl1",
  server: false

config :logger, level: :warning

config :phoenix, :plug_init_mode, :runtime

config :phoenix_live_view,
  enable_expensive_runtime_checks: true

config :phoenix,
  sort_verified_routes_query_params: true
