# Imagem de desenvolvimento do Phoenix.
FROM elixir:1.20.4-otp-28

RUN apt-get update \
    && apt-get install -y --no-install-recommends inotify-tools \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app
RUN mix local.hex --force && mix local.rebar --force

COPY mix.exs mix.lock ./
RUN mix deps.get && mix deps.compile

COPY . .
RUN mix assets.setup && mix assets.build
