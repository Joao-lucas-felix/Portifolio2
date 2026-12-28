# Registro de issues

Consulte a issue no GitHub para obter a especificação e os critérios de aceite vigentes. Atualize este registro conforme o trabalho avança, com o estado, a branch, o PR, decisões, verificações e pendências.

| Issue | Estado |
| --- | --- |
| [#1 · Modelar projetos e publicações][1] | Integrada em dev pelo [PR #10](https://github.com/Joao-lucas-felix/Portifolio2/pull/10) |
| [#2 · Autenticar e proteger a área administrativa][2] | Integrada em dev pelo [PR #11](https://github.com/Joao-lucas-felix/Portifolio2/pull/11) |
| [#3 · Integrar anexos locais e controlar a visibilidade][3] | Integrada em dev pelo [PR #12](https://github.com/Joao-lucas-felix/Portifolio2/pull/12) |
| [#4 · Construir o painel de gestão de conteúdo][4] | Integrada em `dev` pelo [PR #13](https://github.com/Joao-lucas-felix/Portifolio2/pull/13) |
| [#5 · Implementar edição e leitura segura de Markdown][5] | [PR #14](https://github.com/Joao-lucas-felix/Portifolio2/pull/14) aberto para `dev`, aguardando revisão humana |
| [#6 · Construir o portfólio público][6] | Aberta |
| [#7 · Entregar a API REST v1 com HATEOAS][7] | Aberta |
| [#8 · Integrar Appwrite Cloud ao armazenamento de anexos][8] | Aberta |
| [#9 · Preparar e validar o primeiro deploy do MVP][9] | Aberta |

## [#1 · Modelar projetos e publicações][1]

- Branch de trabalho `feat/content-modelation`, criada a partir de `dev`.
- Projetos e publicações usam a mesma entrada de catálogo, com slug único e categorias de programação, artes visuais, música e escrita.
- Entradas começam como rascunho. Ao publicar, o contexto registra a data em UTC. Ao despublicar, limpa a data e remove a entrada das consultas públicas.
- O contexto armazena o Markdown original e aceita links opcionais HTTP(S) para repositório e demonstração.

- Verificação: `mix precommit` passou com 9 testes.

## [#2 · Autenticar e proteger a área administrativa][2]

- Branch de trabalho `feat/admin-auth`, criada a partir de `dev`.
- Escopo inclui credenciais de ambiente, renovação e revogação de sessão e proteção de rotas, LiveViews e eventos.
- PBKDF2-HMAC-SHA256 da OTP verifica as senhas. O banco armazena apenas o resumo dos tokens com prazo de oito horas.
- Verificação: `mix precommit` passou com 13 testes na base atualizada, incluindo rejeição de acesso, renovação de sessão, logout e bloqueio de eventos após revogação.
- Integração local via Docker Compose: formulário, login, acesso autenticado, logout e novo bloqueio de acesso verificados por HTTP.

## [#3 · Integrar anexos locais e controlar a visibilidade][3]

- Branch `feat/local-attachments`, criada a partir de `dev` após a integração das issues #1 e #2.
- Escopo: validar e armazenar anexos fora de `priv/static`, servir downloads conforme a publicação e a sessão administrativa, e tratar repetição, falhas parciais e limpeza de órfãos.
- Formatos aceitos: PDF, PNG, JPEG, GIF, WebP, MP3 e WAV, até 10 MiB. A validação confere a extensão e o cabeçalho do arquivo.
- O UUID identifica o arquivo e permite repetir o mesmo upload. A limpeza pode ser executada após exclusões ou interrupções de gravação.
- Verificação: `mix precommit` passou com 16 testes. `docker compose config --quiet` validou a configuração do volume.
- Commit `ee5ff35` publicado em `feat/local-attachments` e enviado para revisão pelo [PR #12](https://github.com/Joao-lucas-felix/Portifolio2/pull/12).

## [#4 · Construir o painel de gestão de conteúdo][4]

- Branch `feat/admin-content`, criada a partir de `dev` com o PR #12 integrado.
- O painel autenticado deve listar, criar, editar, excluir, publicar e despublicar entradas, incluir e remover anexos e exibir erros de validação e armazenamento.
- O cadastro da entrada precede o envio de anexos. Ao remover um anexo ou excluir a entrada, o painel executa a limpeza de órfãos e informa se ela ficou pendente.
- Verificação: `mix precommit` passou com 20 testes, incluindo validação do formulário, operações do catálogo, acesso anônimo negado, remoção de arquivos e falhas de formato e armazenamento. `git diff --check` passou.

## [#5 · Implementar edição e leitura segura de Markdown][5]

- Branch `feat/safe-markdown`, criada a partir de `dev` após a integração da issue #4.
- O painel deve importar arquivos `.md` em UTF-8 para o editor e exibir uma prévia. A renderização será compartilhada com o site, preservará o texto original no banco e produzirá HTML sanitizado.
- A verificação deve cobrir links, blocos de código, scripts e URLs inseguras.
- O renderizador compartilhado usa MDEx 0.16 e seu parser nativo. O HTML embutido é escapado e o resultado passa pelo sanitizador antes da renderização em HEEx.
- A importação aceita um arquivo `.md` em UTF-8 de até 256 KiB. Atualiza o editor e a prévia, mantém os demais campos e só grava ao salvar a entrada. O salvamento preserva as quebras de linha originais quando o navegador apenas as normaliza.
- Verificação: `mix precommit` passou com 24 testes, incluindo links, código, scripts, URLs inseguras, importação válida e inválida e preservação da fonte. `git diff --check` passou.
- Teste manual: o build Docker falhou no download do Tailwind 4.3.3 por `max_path_length_reached` na validação TLS. O Phoenix foi iniciado no WSL com os binários de assets já instalados e o PostgreSQL do Compose.
- O usuário confirmou o funcionamento da prévia no painel. O commit `7b9016b` foi publicado em `feat/safe-markdown` e enviado para revisão pelo [PR #14](https://github.com/Joao-lucas-felix/Portifolio2/pull/14).

[1]: https://github.com/Joao-lucas-felix/Portifolio2/issues/1
[2]: https://github.com/Joao-lucas-felix/Portifolio2/issues/2
[3]: https://github.com/Joao-lucas-felix/Portifolio2/issues/3
[4]: https://github.com/Joao-lucas-felix/Portifolio2/issues/4
[5]: https://github.com/Joao-lucas-felix/Portifolio2/issues/5
[6]: https://github.com/Joao-lucas-felix/Portifolio2/issues/6
[7]: https://github.com/Joao-lucas-felix/Portifolio2/issues/7
[8]: https://github.com/Joao-lucas-felix/Portifolio2/issues/8
[9]: https://github.com/Joao-lucas-felix/Portifolio2/issues/9
