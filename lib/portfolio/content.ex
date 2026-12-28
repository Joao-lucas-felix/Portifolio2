defmodule Portfolio.Content do
  @moduledoc """
  Gerencia as entradas do portfólio e suas transições de publicação.
  """

  import Ecto.Query
  alias Portfolio.Content.{Attachment, Attachments, Entry}
  alias Portfolio.Repo

  # Lista todas as entradas para gestão, da mais recente à mais antiga.
  def list_entries do
    Repo.all(from entry in Entry, order_by: [desc: entry.inserted_at, desc: entry.id])
  end

  # Busca uma entrada pelo ID em qualquer estado e lança uma exceção se ela não existir.
  def get_entry!(id), do: Repo.get!(Entry, id)

  # Busca uma entrada por ID, retornando nil se ela já foi removida.
  def get_entry(id), do: Repo.get(Entry, id)

  # Prepara o changeset dos campos editáveis para validação sem gravar no banco.
  def change_entry(%Entry{} = entry, attrs \\ %{}), do: Entry.changeset(entry, attrs)

  # Valida os atributos e grava uma nova entrada como rascunho.
  def create_entry(attrs) do
    %Entry{}
    |> change_entry(attrs)
    |> Repo.insert()
  end

  # Valida e grava os campos editáveis de uma entrada existente.
  def update_entry(%Entry{} = entry, attrs) do
    entry
    |> change_entry(attrs)
    |> Repo.update(stale_error_field: :title, stale_error_message: "a entrada foi excluída")
  end

  # Exclui a entrada do catálogo e retorna o resultado da operação no banco.
  def delete_entry(%Entry{} = entry), do: Repo.delete(entry, allow_stale: true)

  # Lista as entradas públicas da publicação mais recente à mais antiga.
  def list_published_entries do
    Repo.all(
      from entry in published_entries(), order_by: [desc: entry.published_at, desc: entry.id]
    )
  end

  # Busca uma entrada pública pelo slug e retorna nil quando ela está indisponível.
  def get_published_entry_by_slug(slug) when is_binary(slug) do
    Repo.get_by(published_entries(), slug: slug)
  end

  # Busca um anexo por UUID e aplica a regra de publicação a visitantes.
  def get_downloadable_attachment(id, admin?) when is_boolean(admin?) do
    with {:ok, id} <- Attachments.cast_id(id) do
      entries = if admin?, do: Entry, else: published_entries()

      Repo.one(
        from attachment in Attachment,
          join: entry in subquery(entries),
          on: entry.id == attachment.entry_id,
          where: attachment.id == ^id
      )
    else
      {:error, :invalid_id} -> nil
    end
  end

  # Publica a entrada com a data atual em UTC e mantém a data se ela já estiver publicada.
  def publish_entry(%Entry{} = entry), do: set_publication_status(entry, :published)

  # Devolve a entrada ao estado de rascunho e limpa a data de publicação.
  def unpublish_entry(%Entry{} = entry), do: set_publication_status(entry, :draft)

  # Aplica o mesmo filtro de visibilidade à listagem e à busca pública por slug.
  defp published_entries do
    from entry in Entry,
      where: entry.status == :published and entry.published_at <= ^DateTime.utc_now()
  end

  # Bloqueia a linha no banco durante a transição para usar o estado mais recente e permitir repetição segura.
  defp set_publication_status(%Entry{id: id}, status) do
    Repo.transact(fn ->
      entry = Repo.one(from entry in Entry, where: entry.id == ^id, lock: "FOR UPDATE")

      case entry do
        nil ->
          {:error, :not_found}

        %Entry{status: ^status} ->
          {:ok, entry}

        %Entry{} ->
          published_at = if status == :published, do: DateTime.utc_now()
          entry |> Entry.publication_changeset(status, published_at) |> Repo.update()
      end
    end)
  end
end
