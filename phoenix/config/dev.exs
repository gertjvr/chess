import Config

config :ash,
  policies: [show_policy_breakdowns?: true],
  keyset_signing_secret: "usl/hbsgvPT2xx4Lm5udcvhJOhxqz5Fw8YHZS4GrKxw"

config :chess, Chess.Repo,
  database: Path.expand("../chess_dev.db", __DIR__),
  pool_size: 5,
  stacktrace: true,
  show_sensitive_data_on_connection_error: true

config :chess, ChessWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}],
  check_origin: false,
  code_reloader: true,
  debug_errors: true,
  secret_key_base: "689FK2sdtQ7Vxp0iO8ZFE+uftJKDYWU2qXOsqc3Foj7oF930TNw5PjdvYhW3YVNM",
  watchers: [
    esbuild: {Esbuild, :install_and_run, [:chess, ~w(--sourcemap=inline --watch)]},
    tailwind: {Tailwind, :install_and_run, [:chess, ~w(--watch)]}
  ]

config :logger, :default_formatter, format: "[$level] $message\n"

config :phoenix, :stacktrace_depth, 20

config :phoenix, :plug_init_mode, :runtime

config :phoenix_live_view,
  # Changing this configuration will require mix clean and a full recompile.
  debug_heex_annotations: true,
  debug_attributes: true,
  enable_expensive_runtime_checks: true
