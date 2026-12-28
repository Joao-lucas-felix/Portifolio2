defmodule PortfolioWeb.AdminLive do
  use PortfolioWeb, :live_view

  alias Portfolio.Content
  alias Portfolio.Content.{Attachments, Entry}
  alias PortfolioWeb.Markdown

  @categories [
    {"Programação", :programming},
    {"Artes visuais", :visual_arts},
    {"Música", :music},
    {"Escrita", :writing}
  ]

  # Prepara as listagens, o editor de rascunhos e a seleção de anexos.
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(
       logout_form: to_form(%{}, as: :logout),
       upload_form: to_form(%{}, as: :attachment),
       markdown_form: to_form(%{}, as: :markdown),
       categories: @categories
     )
     |> allow_upload(:attachment, Attachments.upload_options())
     |> allow_upload(:markdown, accept: ~w(.md), max_entries: 1, max_file_size: 256 * 1024)
     |> refresh_entries()
     |> edit_entry(%Entry{})}
  end

  # Recebe a seleção do arquivo e deixa o LiveView aplicar as restrições do upload.
  def handle_event("validate-markdown", _params, socket), do: {:noreply, socket}

  # Substitui somente o Markdown do formulário quando o arquivo é UTF-8 válido.
  def handle_event("import-markdown", _params, socket) do
    case uploaded_entries(socket, :markdown) do
      {[_upload], []} ->
        [result] = consume_uploaded_entries(socket, :markdown, &read_markdown/2)

        case result do
          {:ok, markdown} ->
            attrs = Map.put(socket.assigns.form.params || %{}, "body_markdown", markdown)

            form =
              socket.assigns.entry |> Content.change_entry(attrs) |> to_form(action: :validate)

            {:noreply, socket |> assign(:form, form) |> put_flash(:info, "Markdown importado.")}

          {:error, message} ->
            {:noreply, put_flash(socket, :error, message)}
        end

      _ ->
        {:noreply, socket}
    end
  end

  # Libera o seletor para uma nova tentativa de importação.
  def handle_event("cancel-markdown", %{"ref" => ref}, socket) do
    {:noreply, cancel_upload(socket, :markdown, ref)}
  end

  # Abre um editor vazio e descarta o upload pendente da entrada anterior.
  def handle_event("new", _params, socket), do: {:noreply, edit_entry(socket, %Entry{})}

  # Abre a entrada selecionada quando ela ainda existe.
  def handle_event("edit", params, socket) do
    with_entry(socket, params, &edit_entry(socket, &1))
  end

  # Apresenta os erros dos campos sem persistir a entrada.
  def handle_event("validate", %{"entry" => attrs}, socket) do
    attrs = preserve_markdown_line_endings(attrs, socket.assigns.form[:body_markdown].value)
    form = socket.assigns.entry |> Content.change_entry(attrs) |> to_form(action: :validate)
    {:noreply, assign(socket, :form, form)}
  end

  # Grava um rascunho novo ou atualiza a entrada em edição.
  def handle_event("save", %{"entry" => attrs}, socket) do
    attrs = preserve_markdown_line_endings(attrs, socket.assigns.form[:body_markdown].value)

    result =
      case socket.assigns.entry do
        %Entry{id: nil} -> Content.create_entry(attrs)
        entry -> Content.update_entry(entry, attrs)
      end

    case result do
      {:ok, saved} ->
        socket =
          socket
          |> refresh_entries()
          |> assign(entry: saved, form: to_form(Content.change_entry(saved)))
          |> put_flash(:info, "Entrada salva.")

        {:noreply, socket}

      {:error, changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end

  # Aplica a transição de publicação escolhida à entrada indicada.
  def handle_event(event, params, socket) when event in ["publish", "unpublish"] do
    with_entry(socket, params, fn entry ->
      result =
        case event do
          "publish" -> Content.publish_entry(entry)
          "unpublish" -> Content.unpublish_entry(entry)
        end

      case result do
        {:ok, updated} ->
          message = if event == "publish", do: "Entrada publicada.", else: "Entrada despublicada."

          socket
          |> refresh_entries()
          |> update(:entry, fn current ->
            if current.id == updated.id, do: updated, else: current
          end)
          |> put_flash(:info, message)

        {:error, _reason} ->
          socket
          |> refresh_entries()
          |> put_flash(:error, "Não foi possível alterar a publicação.")
      end
    end)
  end

  # Exclui a entrada e limpa arquivos que perderam o vínculo com o catálogo.
  def handle_event("delete", params, socket) do
    with_entry(socket, params, fn entry ->
      case Content.delete_entry(entry) do
        {:ok, _deleted} ->
          socket =
            if socket.assigns.entry.id == entry.id, do: edit_entry(socket, %Entry{}), else: socket

          socket |> refresh_entries() |> finish_removal("Entrada excluída.")

        {:error, _changeset} ->
          put_flash(socket, :error, "Não foi possível excluir a entrada.")
      end
    end)
  end

  # Recebe a seleção para que o LiveView valide o arquivo antes do envio.
  def handle_event("validate-upload", _params, socket), do: {:noreply, socket}

  # Persiste o arquivo validado e atualiza os anexos exibidos.
  def handle_event("upload", _params, %{assigns: %{entry: %Entry{id: id} = entry}} = socket)
      when not is_nil(id) do
    case uploaded_entries(socket, :attachment) do
      {[_upload], []} -> {:noreply, store_upload(socket, entry)}
      {_completed, _pending} -> {:noreply, socket}
    end
  end

  # Informa que a entrada precisa existir antes de aceitar arquivos.
  def handle_event("upload", _params, socket) do
    {:noreply, put_flash(socket, :error, "Salve a entrada antes de anexar arquivos.")}
  end

  # Cancela o arquivo selecionado para permitir uma nova escolha.
  def handle_event("cancel-upload", %{"ref" => ref}, socket) do
    {:noreply, cancel_upload(socket, :attachment, ref)}
  end

  # Remove apenas anexos vinculados à entrada em edição.
  def handle_event(
        "remove-attachment",
        %{"id" => id},
        %{assigns: %{entry: %Entry{id: entry_id} = entry}} = socket
      )
      when not is_nil(entry_id) do
    case Attachments.remove(entry, id) do
      {:ok, attachment} ->
        {:noreply,
         socket |> stream_delete(:attachments, attachment) |> finish_removal("Anexo removido.")}

      {:error, :not_found} ->
        {:noreply,
         socket
         |> stream(:attachments, Attachments.list(entry), reset: true)
         |> put_flash(:error, "Anexo indisponível.")}
    end
  end

  # Ignora solicitações de remoção recebidas depois que o editor saiu da entrada.
  def handle_event("remove-attachment", _params, socket), do: {:noreply, socket}

  # Mantém as quebras originais quando o navegador normaliza o texto sem outras alterações.
  defp preserve_markdown_line_endings(%{"body_markdown" => submitted} = attrs, original)
       when is_binary(submitted) and is_binary(original) do
    if String.replace(submitted, ~r/\r\n?/, "\n") == String.replace(original, ~r/\r\n?/, "\n") do
      Map.put(attrs, "body_markdown", original)
    else
      attrs
    end
  end

  defp preserve_markdown_line_endings(attrs, _original), do: attrs

  # Verifica a extensão e lê o arquivo temporário sem modificar os bytes do original.
  defp read_markdown(%{path: path}, upload) do
    with ".md" <- upload.client_name |> Path.extname() |> String.downcase(:ascii),
         {:ok, markdown} <- File.read(path) do
      if String.valid?(markdown) and not String.contains?(markdown, <<0>>) do
        {:ok, {:ok, markdown}}
      else
        {:ok, {:error, "Selecione um arquivo Markdown de texto em UTF-8."}}
      end
    else
      {:error, _reason} ->
        {:ok, {:error, "Não foi possível ler o arquivo Markdown."}}

      _extension ->
        {:ok, {:error, markdown_upload_error(:not_accepted)}}
    end
  end

  # Consome o arquivo concluído e apresenta o resultado do armazenamento.
  defp store_upload(socket, entry) do
    results =
      consume_uploaded_entries(socket, :attachment, fn %{path: path}, upload ->
        result =
          Attachments.store(entry, Ecto.UUID.generate(), %Plug.Upload{
            path: path,
            filename: upload.client_name
          })

        {:ok, result}
      end)

    case results do
      [{:ok, attachment}] ->
        socket |> stream_insert(:attachments, attachment) |> put_flash(:info, "Anexo incluído.")

      [{:error, reason}] ->
        put_flash(socket, :error, upload_error(reason))
    end
  end

  # Valida o identificador recebido e informa quando a entrada já está indisponível.
  defp with_entry(socket, params, operation) do
    with %{"id" => value} when is_binary(value) <- params,
         {id, ""} when id > 0 and id <= 9_223_372_036_854_775_807 <- Integer.parse(value),
         %Entry{} = entry <- Content.get_entry(id) do
      {:noreply, operation.(entry)}
    else
      _missing ->
        {:noreply, socket |> refresh_entries() |> put_flash(:error, "Entrada indisponível.")}
    end
  end

  # Atualiza o catálogo exibido com os estados mais recentes.
  defp refresh_entries(socket), do: stream(socket, :entries, Content.list_entries(), reset: true)

  # Troca o formulário, cancela uploads pendentes e carrega os anexos da entrada.
  defp edit_entry(socket, entry) do
    socket =
      Enum.reduce([:attachment, :markdown], socket, fn name, acc ->
        Enum.reduce(acc.assigns.uploads[name].entries, acc, fn upload, acc ->
          cancel_upload(acc, name, upload.ref)
        end)
      end)

    attachments = if entry.id, do: Attachments.list(entry), else: []

    socket
    |> assign(entry: entry, form: to_form(Content.change_entry(entry)))
    |> stream(:attachments, attachments, reset: true)
  end

  # Informa o resultado da remoção e avisa se a limpeza física precisar ser repetida.
  defp finish_removal(socket, message) do
    case Attachments.cleanup_orphans() do
      {:ok, _count} ->
        put_flash(socket, :info, message)

      {:error, _reason} ->
        put_flash(socket, :error, message <> " A limpeza dos arquivos ficou pendente.")
    end
  end

  # Descreve como corrigir os erros de seleção do arquivo Markdown.
  defp markdown_upload_error(reason) do
    case reason do
      :too_large -> "O arquivo Markdown excede 256 KiB."
      :too_many_files -> "Selecione um arquivo por vez."
      :not_accepted -> "Selecione um arquivo com extensão .md."
      _ -> "Não foi possível enviar o arquivo Markdown."
    end
  end

  # Traduz erros de seleção, validação e armazenamento para mensagens do painel.
  defp upload_error(reason) do
    case reason do
      :too_large -> "O arquivo excede 10 MiB."
      :too_many_files -> "Selecione um arquivo por vez."
      :not_accepted -> "O formato do arquivo não é aceito."
      :invalid_format -> "O conteúdo do arquivo não corresponde a um formato aceito."
      :invalid_filename -> "O nome do arquivo é inválido."
      _reason -> "Não foi possível armazenar o anexo."
    end
  end
end
