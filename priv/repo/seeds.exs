# Script for populating the database. You can run it as:
#
#     mix run priv/repo/seeds.exs
#
# Inside the script, you can read and write to any of your
# repositories directly:
#
#     MultiAuthApp.Repo.insert!(%MultiAuthApp.SomeSchema{})
#
# We recommend using the bang functions (`insert!`, `update!`
# and so on) as they will fail if something goes wrong.

# priv/repo/seeds.exs

# Create a test admin
{:ok, admin} =
  MultiAuthApp.Accounts.register_admin(%{
    email: "admin@example.com",
    password: "AdminPassword123!"
  })

# Optionally confirm the admin immediately
MultiAuthApp.Repo.update!(
  Ecto.Changeset.change(admin,
    confirmed_at: NaiveDateTime.utc_now() |> NaiveDateTime.truncate(:second)
  )
)

IO.puts("Admin created: admin@example.com / AdminPassword123!")

# Create a test client
{:ok, client} =
  MultiAuthApp.Accounts.register_client(%{
    email: "client@example.com",
    password: "ClientPassword123!"
  })

# Optionally confirm the client immediately
MultiAuthApp.Repo.update!(
  Ecto.Changeset.change(client,
    confirmed_at: NaiveDateTime.utc_now() |> NaiveDateTime.truncate(:second)
  )
)

IO.puts("Client created: client@example.com / ClientPassword123!")
