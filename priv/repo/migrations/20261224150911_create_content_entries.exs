defmodule Portfolio.Repo.Migrations.CreateContentEntries do
  use Ecto.Migration

  # Cria a tabela do catálogo e as restrições que garantem a unicidade do slug e a coerência da publicação.
  def change do
    create table(:content_entries) do
      add :title, :string, null: false
      add :slug, :string, null: false
      add :description, :text, null: false
      add :category, :string, null: false
      add :status, :string, null: false, default: "draft"
      add :published_at, :utc_datetime_usec
      add :body_markdown, :text
      add :repository_url, :text
      add :demo_url, :text

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:content_entries, [:slug])
    create index(:content_entries, [:status, :published_at, :id])

    create constraint(:content_entries, :content_entries_slug_format,
             check: "slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'"
           )

    create constraint(:content_entries, :content_entries_category,
             check: "category IN ('programming', 'visual_arts', 'music', 'writing')"
           )

    create constraint(:content_entries, :content_entries_publication_state,
             check: """
             (status = 'draft' AND published_at IS NULL) OR
             (status = 'published' AND published_at IS NOT NULL)
             """
           )
  end
end
