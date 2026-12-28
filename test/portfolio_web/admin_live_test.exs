defmodule PortfolioWeb.AdminLiveTest do
  use PortfolioWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias Portfolio.{Admin, Content}
  alias Portfolio.Content.Attachments

  @moduletag :tmp_dir

  setup %{conn: conn, tmp_dir: directory} do
    root = Path.join(directory, "attachments")
    previous_root = Application.fetch_env(:portfolio, :attachments_root)
    Application.put_env(:portfolio, :attachments_root, root)

    on_exit(fn ->
      case previous_root do
        {:ok, value} -> Application.put_env(:portfolio, :attachments_root, value)
        :error -> Application.delete_env(:portfolio, :attachments_root)
      end
    end)

    {:ok, token} = Admin.start_session()
    {:ok, view, _html} = conn |> init_test_session(%{admin_token: token}) |> live(~p"/admin")
    %{view: view, root: root}
  end

  test "valida, cria, edita, publica, despublica e exclui entradas", %{view: view} do
    form(view, "#admin-entry-form", entry: %{title: ""}) |> render_change()
    assert has_element?(view, "#admin-entry-form p", "can't be blank")
    refute has_element?(view, "#admin-upload-form")

    entry = create_entry(view)
    assert has_element?(view, "#entries-#{entry.id}", "Projeto")
    assert has_element?(view, "#admin-upload-form")

    element(view, "#admin-new-entry") |> render_click()
    refute has_element?(view, "#admin-upload-form")
    element(view, "#admin-edit-#{entry.id}") |> render_click()
    form(view, "#admin-entry-form", entry: %{title: "Projeto revisado"}) |> render_submit()
    assert has_element?(view, "#entries-#{entry.id}", "Projeto revisado")
    assert Content.get_entry!(entry.id).title == "Projeto revisado"

    element(view, "#admin-publish-#{entry.id}") |> render_click()
    assert has_element?(view, "#admin-unpublish-#{entry.id}")
    assert Content.get_published_entry_by_slug(entry.slug).id == entry.id

    element(view, "#admin-unpublish-#{entry.id}") |> render_click()
    assert has_element?(view, "#admin-publish-#{entry.id}")
    refute Content.get_published_entry_by_slug(entry.slug)

    element(view, "#admin-delete-#{entry.id}") |> render_click()
    refute has_element?(view, "#entries-#{entry.id}")
    refute Content.get_entry(entry.id)
  end

  test "inclui e remove um anexo da entrada", %{view: view} do
    entry = create_entry(view)
    upload(view, "projeto.pdf", "%PDF-1.7")
    assert [attachment] = Attachments.list(entry)
    assert has_element?(view, "#attachments-#{attachment.id} a", "projeto.pdf")
    assert File.exists?(Attachments.path(attachment))

    element(view, "#admin-remove-#{attachment.id}") |> render_click()
    refute has_element?(view, "#attachments-#{attachment.id}")
    assert Attachments.list(entry) == []
    refute File.exists?(Attachments.path(attachment))
  end

  test "exclui a entrada com seus anexos", %{view: view} do
    entry = create_entry(view)
    upload(view, "projeto.pdf", "%PDF-1.7")
    assert [attachment] = Attachments.list(entry)

    element(view, "#admin-delete-#{entry.id}") |> render_click()

    refute has_element?(view, "#admin-upload-form")
    assert Attachments.list(entry) == []
    refute File.exists?(Attachments.path(attachment))
  end

  test "exibe falhas de formato e armazenamento sem cadastrar anexos", %{view: view, root: root} do
    entry = create_entry(view)
    upload(view, "projeto.pdf", "invalid")
    assert has_element?(view, "[role=alert]", "O conteúdo do arquivo não corresponde")

    File.write!(root, "bloqueia a criação do diretório")
    upload(view, "projeto.pdf", "%PDF-1.7")
    assert has_element?(view, "[role=alert]", "Não foi possível armazenar o anexo.")
    assert Attachments.list(entry) == []
  end

  test "importa Markdown em UTF-8, atualiza a prévia e só grava ao salvar", %{view: view} do
    markdown = "# Publicação\r\n\r\nVeja [o projeto](https://example.com).\r\n"

    form(view, "#admin-entry-form",
      entry: %{title: "Projeto", slug: "projeto", description: "Descrição", category: "writing"}
    )
    |> render_change()

    import_markdown(view, markdown)

    assert has_element?(view, "#admin-markdown-preview h1", "Publicação")
    assert has_element?(view, "#admin-markdown-preview a[href='https://example.com']")
    assert Content.list_entries() == []

    form(view, "#admin-entry-form",
      entry: %{body_markdown: String.replace(markdown, "\r\n", "\n")}
    )
    |> render_submit()

    assert [%{title: "Projeto", body_markdown: ^markdown}] = Content.list_entries()
  end

  test "rejeita arquivo que não é UTF-8 e mantém a prévia do texto digitado", %{view: view} do
    form(view, "#admin-entry-form", entry: %{body_markdown: "**Texto digitado**"})
    |> render_change()

    import_markdown(view, <<255>>)

    assert has_element?(view, "[role=alert]", "UTF-8")
    assert has_element?(view, "#admin-markdown-preview strong", "Texto digitado")
  end

  # Envia um arquivo Markdown pelo formulário dedicado à importação.
  defp import_markdown(view, content) do
    input =
      file_input(view, "#admin-markdown-import", :markdown, [
        %{name: "projeto.md", content: content, type: "text/markdown", size: byte_size(content)}
      ])

    render_upload(input, "projeto.md")
    form(view, "#admin-markdown-import") |> render_submit()
  end

  # Cria um rascunho pelo formulário e retorna o registro gravado.
  defp create_entry(view) do
    form(view, "#admin-entry-form",
      entry: %{title: "Projeto", slug: "projeto", description: "Descrição", category: "writing"}
    )
    |> render_submit()

    [entry] = Content.list_entries()
    entry
  end

  # Seleciona e envia o arquivo pelo formulário de anexos.
  defp upload(view, name, content) do
    input =
      file_input(view, "#admin-upload-form", :attachment, [
        %{name: name, content: content, type: "application/pdf", size: byte_size(content)}
      ])

    render_upload(input, name)
    form(view, "#admin-upload-form") |> render_submit()
  end
end
