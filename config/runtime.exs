import Config

config :portfolio,
       :admin_credentials,
       {System.get_env("ADMIN_USERNAME"), System.get_env("ADMIN_PASSWORD_HASH")}

# Em releases, defina PHX_SERVER=true para iniciar o servidor HTTP.
if System.get_env("PHX_SERVER") do
  config :portfolio, PortfolioWeb.Endpoint, server: true
end

config :portfolio, PortfolioWeb.Endpoint,
  http: [port: String.to_integer(System.get_env("PORT", "4000"))]

if config_env() == :dev do
  config :portfolio, PortfolioWeb.Endpoint,
    live_reload: [
      web_console_logger: true,
      patterns: [
        # Arquivos estáticos, exceto uploads.
        ~r"priv/static/(?!uploads/).*\.(js|css|png|jpeg|jpg|gif|svg)$"E,
        ~r"priv/gettext/.*\.po$"E,
        ~r"lib/portfolio_web/router\.ex$"E,
        ~r"lib/portfolio_web/(controllers|live|components)/.*\.(ex|heex)$"E
      ]
    ]
end

if config_env() == :prod do
  database_url =
    System.get_env("DATABASE_URL") ||
      raise """
      environment variable DATABASE_URL is missing.
      For example: ecto://USER:PASS@HOST/DATABASE
      """

  maybe_ipv6 = if System.get_env("ECTO_IPV6") in ~w(true 1), do: [:inet6], else: []

  config :portfolio, Portfolio.Repo,
    url: database_url,
    pool_size: String.to_integer(System.get_env("POOL_SIZE") || "10"),
    socket_options: maybe_ipv6

  # A chave de produção vem do ambiente e protege a assinatura dos cookies.
  secret_key_base =
    System.get_env("SECRET_KEY_BASE") ||
      raise """
      environment variable SECRET_KEY_BASE is missing.
      You can generate one by calling: mix phx.gen.secret
      """

  host = System.get_env("PHX_HOST") || "example.com"

  config :portfolio, :dns_cluster_query, System.get_env("DNS_CLUSTER_QUERY")

  config :portfolio, PortfolioWeb.Endpoint,
    url: [host: host, port: 443, scheme: "https"],
    http: [
      ip: {0, 0, 0, 0, 0, 0, 0, 0}
    ],
    secret_key_base: secret_key_base
end
