defmodule PortfolioWeb.AttachmentControllerTest do
  use PortfolioWeb.ConnCase, async: false

  alias Portfolio.{Admin, Content, Repo}
  alias Portfolio.Content.{Attachment, Attachments}

  @pdf "%PDF-1.7\nexample\n%%EOF"
  @moduletag :tmp_dir

  setup %{tmp_dir: directory} do
    root = Path.join(directory, "attachments")
    previous_root = Application.fetch_env(:portfolio, :attachments_root)
    Application.put_env(:portfolio, :attachments_root, root)

    on_exit(fn ->
      case previous_root do
        {:ok, value} -> Application.put_env(:portfolio, :attachments_root, value)
        :error -> Application.delete_env(:portfolio, :attachments_root)
      end
    end)

    {:ok, entry} =
      Content.create_entry(%{
        title: "Anexo de projeto",
        slug: "anexo-de-projeto",
        description: "Exemplo de anexo.",
        category: :writing
      })

    source = Path.join(directory, "upload")
    File.write!(source, @pdf)
    upload = %Plug.Upload{filename: "projeto.pdf", path: source, content_type: "text/plain"}
    {:ok, entry: entry, upload: upload, root: root}
  end

  test "autoriza o rascunho pela sessão e revoga acesso público após despublicar", ctx do
    id = Ecto.UUID.generate()
    assert {:ok, _attachment} = Attachments.store(ctx.entry, id, ctx.upload)
    url = ~p"/attachments/#{id}"

    assert response(get(ctx.conn, url), 404) == ""
    assert response(get(ctx.conn, ~p"/attachments/invalid"), 404) == ""

    {:ok, token} = Admin.start_session()
    admin_conn = init_test_session(ctx.conn, %{admin_token: token})
    assert response(get(admin_conn, url), 200) == @pdf
    Admin.end_session(token)
    assert response(get(admin_conn, url), 404) == ""

    assert {:ok, published} = Content.publish_entry(ctx.entry)
    conn = ctx.conn |> put_req_header("accept", "application/pdf") |> get(url)
    assert response(conn, 200) == @pdf
    assert ["application/pdf"] = get_resp_header(conn, "content-type")
    assert ["private, no-store"] = get_resp_header(conn, "cache-control")
    assert ["nosniff"] = get_resp_header(conn, "x-content-type-options")
    assert [disposition] = get_resp_header(conn, "content-disposition")
    assert disposition =~ "attachment;"
    assert disposition =~ "projeto.pdf"

    assert {:ok, _draft} = Content.unpublish_entry(published)
    assert response(get(ctx.conn, url), 404) == ""
  end

  test "valida conteúdo e tamanho e reutiliza apenas uploads idênticos", ctx do
    id = Ecto.UUID.generate()

    assert {:error, :invalid_format} =
             Attachments.store(ctx.entry, id, %{ctx.upload | filename: "projeto.png"})

    assert {:ok, attachment} = Attachments.store(ctx.entry, id, ctx.upload)
    assert attachment.filename == "projeto.pdf"
    assert attachment.content_type == "application/pdf"
    assert attachment.byte_size == byte_size(@pdf)
    assert {:ok, ^attachment} = Attachments.store(ctx.entry, id, ctx.upload)

    File.write!(ctx.upload.path, String.replace(@pdf, "example", "changed"))
    assert {:error, :attachment_conflict} = Attachments.store(ctx.entry, id, ctx.upload)
    assert File.read!(Attachments.path(attachment)) == @pdf

    File.write!(ctx.upload.path, :binary.copy("a", 10 * 1024 * 1024 + 1))
    assert {:error, :too_large} = Attachments.store(ctx.entry, Ecto.UUID.generate(), ctx.upload)
  end

  test "reverte a gravação parcial e limpa somente arquivos órfãos ou temporários", ctx do
    id = Ecto.UUID.generate()
    File.write!(ctx.root, "bloqueia a criação do diretório")
    assert {:error, _reason} = Attachments.store(ctx.entry, id, ctx.upload)
    refute Repo.get(Attachment, id)

    File.rm!(ctx.root)
    assert {:ok, attachment} = Attachments.store(ctx.entry, id, ctx.upload)

    temporary = Attachments.path(attachment) <> ".part"
    unrelated = Path.join(ctx.root, "keep.txt")
    File.write!(temporary, "incompleto")
    File.write!(unrelated, "preservado")

    assert {:ok, 1} = Attachments.cleanup_orphans()
    refute File.exists?(temporary)
    assert File.exists?(Attachments.path(attachment))

    assert {:ok, _entry} = Content.delete_entry(ctx.entry)
    refute Repo.get(Attachment, id)
    assert {:ok, 1} = Attachments.cleanup_orphans()
    assert {:ok, 0} = Attachments.cleanup_orphans()
    refute File.exists?(Attachments.path(attachment))
    assert File.exists?(unrelated)
  end
end
