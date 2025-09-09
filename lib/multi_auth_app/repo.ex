defmodule MultiAuthApp.Repo do
  use Ecto.Repo,
    otp_app: :multi_auth_app,
    adapter: Ecto.Adapters.Postgres
end
