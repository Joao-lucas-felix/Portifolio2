# Registro de issues

Consulte a issue no GitHub para obter a especificação e os critérios de aceite vigentes. Atualize este registro conforme o trabalho avança, com o estado, a branch, o PR, decisões, verificações e pendências.

| Issue | Estado |
| --- | --- |
| [#1 · Modelar projetos e publicações][1] | Implementada localmente, aguardando PR |
| [#2 · Autenticar e proteger a área administrativa][2] | Aberta |
| [#3 · Integrar anexos locais e controlar a visibilidade][3] | Aberta |
| [#4 · Construir o painel de gestão de conteúdo][4] | Aberta |
| [#5 · Implementar edição e leitura segura de Markdown][5] | Aberta |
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

[1]: https://github.com/Joao-lucas-felix/Portifolio2/issues/1
[2]: https://github.com/Joao-lucas-felix/Portifolio2/issues/2
[3]: https://github.com/Joao-lucas-felix/Portifolio2/issues/3
[4]: https://github.com/Joao-lucas-felix/Portifolio2/issues/4
[5]: https://github.com/Joao-lucas-felix/Portifolio2/issues/5
[6]: https://github.com/Joao-lucas-felix/Portifolio2/issues/6
[7]: https://github.com/Joao-lucas-felix/Portifolio2/issues/7
[8]: https://github.com/Joao-lucas-felix/Portifolio2/issues/8
[9]: https://github.com/Joao-lucas-felix/Portifolio2/issues/9
