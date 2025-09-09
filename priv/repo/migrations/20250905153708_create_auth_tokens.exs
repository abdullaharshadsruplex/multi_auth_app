defmodule MultiAuthApp.Repo.Migrations.CreateAuthTokens do
  use Ecto.Migration

  def change do
    create table(:admin_tokens) do
      add :admin_id, references(:admins, on_delete: :delete_all), null: false
      add :token, :binary, null: false
      add :context, :string, null: false
      add :sent_to, :string

      timestamps(updated_at: false)
    end

    create table(:client_tokens) do
      add :client_id, references(:clients, on_delete: :delete_all), null: false
      add :token, :binary, null: false
      add :context, :string, null: false
      add :sent_to, :string

      timestamps(updated_at: false)
    end

    create index(:admin_tokens, [:admin_id])
    create unique_index(:admin_tokens, [:context, :token])
    create index(:client_tokens, [:client_id])
    create unique_index(:client_tokens, [:context, :token])
  end
end
