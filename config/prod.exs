import Config

# O comando mix assets.deploy gera o manifesto de arquivos estáticos usado em produção.
config :portfolio, PortfolioWeb.Endpoint, cache_static_manifest: "priv/static/cache_manifest.json"

# Configura o redirecionamento HTTPS e o HSTS em tempo de compilação.
config :portfolio, PortfolioWeb.Endpoint,
  force_ssl: [
    rewrite_on: [:x_forwarded_proto],
    exclude: [
      hosts: ["localhost", "127.0.0.1"]
    ]
  ]

config :swoosh, api_client: Swoosh.ApiClient.Req

config :swoosh, local: false

config :logger, level: :info
