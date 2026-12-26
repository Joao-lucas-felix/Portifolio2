defmodule Portfolio.Repo.Migrations.CreateAttachments do
  use Ecto.Migration

  # Cria os metadados e remove a referência junto com a entrada.
  def change do
    create table(:attachments, primary_key: false) do
      add :id, :uuid, primary_key: true
      add :entry_id, references(:content_entries, on_delete: :delete_all), null: false
      add :filename, :string, null: false
      add :content_type, :string, null: false
      add :byte_size, :integer, null: false
      timestamps(type: :utc_datetime)
    end

    create index(:attachments, [:entry_id])
  end
end
