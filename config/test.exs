import Config

# MIX_TEST_PARTITION separa os bancos quando os testes são distribuídos em partições.
config :portfolio, Portfolio.Repo,
  username: "postgres",
  password: "postgres",
  hostname: System.get_env("DATABASE_HOST", "localhost"),
  database: "portfolio_test#{System.get_env("MIX_TEST_PARTITION")}",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: System.schedulers_online() * 2

config :portfolio, PortfolioWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "6yea6Ryk2fk4a7IPLRVF7xPLRfjsNTKU/22oFa0y2Gck6Sdca7Rn1bo6GMbTva/h",
  server: false

config :portfolio, Portfolio.Mailer, adapter: Swoosh.Adapters.Test

config :swoosh, :api_client, false

config :logger, level: :warning

config :phoenix, :plug_init_mode, :runtime

config :phoenix_live_view,
  enable_expensive_runtime_checks: true

# Ordena os parâmetros das rotas verificadas para facilitar comparações de URLs.
config :phoenix,
  sort_verified_routes_query_params: true
