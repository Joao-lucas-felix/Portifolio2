# Portfólio pessoal

Aplicação Phoenix para reunir trabalhos de programação, artes visuais, música e escrita criativa. Esta etapa entrega a estrutura inicial com Elixir, Phoenix, LiveView, Ecto e PostgreSQL.

O MVP prevê páginas públicas com galeria, player de áudio, leitura de Markdown e acesso a PDFs. Um administrador gerenciará a publicação de conteúdo e anexos. A API REST será versionada em `/api/v1` e terá links HATEOAS. O [guia do projeto](AGENTS.md) descreve o escopo e a hospedagem prevista.

## Desenvolvimento com Docker Compose

Na raiz do projeto, execute em um terminal com acesso ao Docker Compose.

```sh
docker compose up --build
```

O Phoenix aguarda o PostgreSQL e cria o banco de desenvolvimento e aplica as migrações na inicialização. Na primeira execução, o download e a compilação das dependências podem levar alguns minutos. Quando o servidor subir, abra [localhost:4000](http://localhost:4000). Os serviços expõem as portas 4000 e 5432 apenas no loopback do host.

O código e os assets ficam na imagem. Após editar o projeto, execute novamente `docker compose up --build`. Use `docker compose down` para parar os serviços e manter os dados do PostgreSQL.

## Desenvolvimento com mise

Para executar o Phoenix no host, pare o serviço `app` e mantenha o PostgreSQL no Compose.

```sh
docker compose stop app
docker compose up -d --wait db
mise exec -- mix setup
mise exec -- mix phx.server
```

No Ubuntu, o pacote `inotify-tools` habilita a atualização automática do navegador ao salvar arquivos quando o Phoenix roda no host.

## Verificações

Com o Compose em execução, rode os comandos abaixo.

```sh
docker compose exec app mix format --check-formatted
docker compose exec app mix compile --warnings-as-errors
docker compose exec app mix test
```

## Anexos locais

O armazenamento aceita PDF, PNG, JPEG, GIF, WebP, MP3 e WAV de até 10 MiB.
`Portfolio.Content.Attachments.store/3` recebe a entrada, um UUID gerado pelo
chamador e um `Plug.Upload`. Reutilize o UUID ao repetir o mesmo upload.

O download fica em `/attachments/:id`. Visitantes podem baixar anexos de
entradas publicadas. Uma sessão administrativa ativa também permite baixar
anexos de rascunhos.

Os arquivos ficam em `storage/attachments`, com volume persistente no Compose.
Após excluir entradas ou interromper uma gravação, execute a limpeza para
remover arquivos sem registro e temporários de uploads.

```sh
docker compose exec app mix run -e 'IO.inspect(Portfolio.Content.Attachments.cleanup_orphans())'
```

## Acesso administrativo

Configure `ADMIN_USERNAME` e `ADMIN_PASSWORD_HASH` no ambiente da aplicação.
Gere o hash em Bash com os comandos abaixo, usando uma senha forte e exclusiva.

```bash
read -rs -p 'Senha administrativa: ' admin_password
printf '\n'
export ADMIN_PASSWORD_HASH="$(
  printf '%s' "$admin_password" |
    mix run --no-start -e 'IO.puts(Portfolio.Admin.hash_password(IO.read(:stdio, :eof)))'
)"
unset admin_password
export ADMIN_USERNAME=admin
```

Execute as migrações e acesse `/admin/login`. O Docker Compose repassa as duas
variáveis do ambiente local. Em produção, configure-as no serviço que executa
a aplicação e sirva a área administrativa via HTTPS. As sessões expiram em
oito horas e são revogadas ao sair.
