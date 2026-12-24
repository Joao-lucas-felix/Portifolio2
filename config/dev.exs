import Config

config :portfolio, Portfolio.Repo,
  username: "postgres",
  password: "postgres",
  hostname: System.get_env("DATABASE_HOST", "localhost"),
  database: "portfolio_dev",
  stacktrace: true,
  show_sensitive_data_on_connection_error: true,
  pool_size: 10

config :portfolio, PortfolioWeb.Endpoint,
  # O Compose publica a porta apenas no loopback do host.
  http: [ip: if(System.get_env("PHX_BIND_ALL") == "true", do: {0, 0, 0, 0}, else: {127, 0, 0, 1})],
  check_origin: false,
  code_reloader: true,
  debug_errors: true,
  secret_key_base: "TfWEqVV4Lr1td+IHWPQ5BZAfKl/cp713qWuvNLkJMh0Mo+UZYleahNy1rNGGPCgy",
  watchers: [
    esbuild: {Esbuild, :install_and_run, [:portfolio, ~w(--sourcemap=inline --watch)]},
    tailwind: {Tailwind, :install_and_run, [:portfolio, ~w(--watch)]}
  ]

config :portfolio, dev_routes: true

config :logger, :default_formatter, format: "[$level] $message\n"

config :phoenix, :stacktrace_depth, 20

# Inicializa os plugs em tempo de execução para agilizar a compilação local.
config :phoenix, :plug_init_mode, :runtime

config :phoenix_live_view,
  # Alterar as anotações exige limpar e recompilar o projeto.
  debug_heex_annotations: true,
  debug_attributes: true,
  enable_expensive_runtime_checks: true

config :swoosh, :api_client, false
