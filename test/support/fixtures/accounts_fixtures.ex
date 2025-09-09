defmodule MultiAuthApp.AccountsFixtures do
  @moduledoc """
  This module defines test helpers for creating
  entities via the `MultiAuthApp.Accounts` context.
  """

  @doc """
  Generate a unique admin email.
  """
  def unique_admin_email, do: "some_email#{System.unique_integer([:positive])}@example.com"

  defp unique_email, do: "user#{System.unique_integer([:positive])}@example.com"
  defp valid_password, do: "ValidPass123!"

  @doc """
  Generate an admin.
  """
  def admin_fixture(attrs \\ %{}) do
    {:ok, admin} =
      attrs
      |> Enum.into(%{
        confirmed_at: ~N[2025-09-04 15:32:00],
        email: unique_admin_email(),
        password: "Some@hashedpassword787"
      })
      |> MultiAuthApp.Accounts.register_admin()

    admin
  end

  @doc """
  Generate a client.
  """
  def client_fixture(attrs \\ %{}) do
    email = Map.get(attrs, :email, unique_email())
    password = Map.get(attrs, :password, valid_password())

    {:ok, client} =
      MultiAuthApp.Accounts.register_client(%{
        email: email,
        password: password
      })

    client
  end
end
