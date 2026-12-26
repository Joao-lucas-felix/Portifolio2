defmodule Portfolio.Repo.Migrations.CreateAdminSessions do
  use Ecto.Migration

  # Armazena tokens resumidos e indexa a expiração para a limpeza de sessões.
  def change do
    create table(:admin_sessions, primary_key: false) do
      add :token_hash, :binary, primary_key: true
      add :expires_at, :naive_datetime, null: false
    end

    create index(:admin_sessions, [:expires_at])
  end
end
