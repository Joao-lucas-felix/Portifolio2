defmodule Portfolio.Content.Entry do
  @moduledoc """
  Entrada do catálogo de projetos e publicações do portfólio.
  """

  use Ecto.Schema
  import Ecto.Changeset

  schema "content_entries" do
    field :title, :string
    field :slug, :string
    field :description, :string
    field :category, Ecto.Enum, values: [:programming, :visual_arts, :music, :writing]
    field :status, Ecto.Enum, values: [:draft, :published], default: :draft
    field :published_at, :utc_datetime_usec
    field :body_markdown, :string
    field :repository_url, :string
    field :demo_url, :string

    timestamps(type: :utc_datetime_usec)
  end

  # Valida os campos editáveis e preserva o Markdown mesmo quando contém apenas espaços ou quebras de linha.
  def changeset(entry, attrs) do
    entry
    |> cast(attrs, [:title, :slug, :description, :category, :repository_url, :demo_url])
    |> cast(attrs, [:body_markdown], empty_values: [])
    |> validate_required([:title, :slug, :description, :category])
    |> validate_length(:title, max: 255)
    |> validate_length(:slug, max: 255)
    |> validate_format(:slug, ~r/\A[a-z0-9]+(?:-[a-z0-9]+)*\z/)
    |> validate_change(:repository_url, &validate_web_url/2)
    |> validate_change(:demo_url, &validate_web_url/2)
    |> unique_constraint(:slug)
    |> check_constraint(:slug, name: :content_entries_slug_format)
    |> check_constraint(:category, name: :content_entries_category)
  end

  # Altera o estado e a data juntos e associa erros da restrição do banco ao campo de estado.
  def publication_changeset(entry, status, published_at) do
    entry
    |> change(status: status, published_at: published_at)
    |> check_constraint(:status, name: :content_entries_publication_state)
  end

  # Aceita URLs HTTP ou HTTPS com host e devolve um erro no campo para os demais valores.
  defp validate_web_url(field, value) do
    case URI.new(value) do
      {:ok, %URI{scheme: scheme, host: host}}
      when scheme in ["http", "https"] and host not in [nil, ""] ->
        []

      _ ->
        [{field, "must be an absolute HTTP or HTTPS URL"}]
    end
  end
end
