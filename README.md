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
