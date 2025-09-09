defmodule MultiAuthApp.Repo.Migrations.CreateClients do
  use Ecto.Migration

  def change do
    create table(:clients) do
      add :email, :string, null: false
      add :hashed_password, :string, null: false
      add :confirmed_at, :naive_datetime
      add :active, :boolean, default: true, null: false

      timestamps()
    end

    create unique_index(:clients, [:email])
  end
end
