# test/multi_auth_app_web/live/client_dashboard_live_test.exs
defmodule MultiAuthAppWeb.ClientDashboardLiveTest do
  use MultiAuthAppWeb.ConnCase

  import Phoenix.LiveViewTest
  import MultiAuthApp.AccountsFixtures

  describe "Client Dashboard" do
    setup do
      client = client_fixture(%{email: "client@example.com"})
      %{client: client}
    end

    test "redirects if client is not logged in", %{conn: conn} do
      result = live(conn, ~p"/clients/dashboard")
      assert {:error, {:redirect, %{to: path, flash: flash}}} = result
      assert path == ~p"/clients/log_in"
      assert flash["error"] == "You must log in to access this page."
    end

    test "displays dashboard for active unconfirmed client", %{conn: conn, client: client} do
      conn = log_in_client(conn, client)
      {:ok, _view, html} = live(conn, ~p"/clients/dashboard")

      assert html =~ "Welcome to your Dashboard"
      assert html =~ "Client Information"
      assert html =~ "Your account details and status"

      # Email display
      assert html =~ "Email"
      assert html =~ "client@example.com"

      # Account status - active by default
      assert html =~ "Account Status"
      assert html =~ "Active"

      # Email confirmation status
      assert html =~ "Email Confirmed"
      assert html =~ "Not confirmed yet"

      # Member since
      assert html =~ "Member Since"
      expected_date = Calendar.strftime(client.inserted_at, "%B %d, %Y")
      assert html =~ expected_date

      # Quick action cards
      assert html =~ "Account Settings"
      assert html =~ ~p"/clients/settings"
      assert html =~ "Manage your account"

      assert html =~ "Sign Out"
      assert html =~ ~p"/clients/log_out"
      assert html =~ "Log out of your account"
    end

    test "displays dashboard for confirmed client", %{conn: conn} do
      client = client_fixture(%{email: "confirmed@example.com"})

      # Manually set confirmed_at for testing
      {:ok, confirmed_client} =
        MultiAuthApp.Repo.update(
          Ecto.Changeset.change(client, confirmed_at: ~N[2025-01-01 12:00:00])
        )

      conn = log_in_client(conn, confirmed_client)
      {:ok, _view, html} = live(conn, ~p"/clients/dashboard")

      assert html =~ "confirmed@example.com"

      # Should show confirmed status
      assert html =~ "Email Confirmed"
      assert html =~ "Confirmed on"
      expected_date = Calendar.strftime(confirmed_client.confirmed_at, "%B %d, %Y")
      assert html =~ expected_date

      # Should not show unconfirmed message
      refute html =~ "Not confirmed yet"
    end

    test "displays all account information correctly", %{conn: conn} do
      client = client_fixture(%{email: "fullinfo@example.com"})

      # Set both confirmed and active
      {:ok, client} =
        MultiAuthApp.Repo.update(
          Ecto.Changeset.change(client,
            confirmed_at: ~N[2025-01-01 12:00:00],
            active: true
          )
        )

      conn = log_in_client(conn, client)
      {:ok, _view, html} = live(conn, ~p"/clients/dashboard")

      # All sections should be present
      assert html =~ "Client Information"
      assert html =~ "fullinfo@example.com"
      assert html =~ "Active"
      assert html =~ "Confirmed on"
      assert html =~ "Member Since"

      # Both action cards
      assert html =~ "Account Settings"
      assert html =~ "Sign Out"
    end

    test "action links have correct styling", %{conn: conn, client: client} do
      conn = log_in_client(conn, client)
      {:ok, _view, html} = live(conn, ~p"/clients/dashboard")

      # Settings link styling
      assert html =~ "text-indigo-600 hover:text-indigo-500"

      # Sign out link styling
      assert html =~ "text-red-600 hover:text-red-500"
    end

    test "displays correct icons for action cards", %{conn: conn, client: client} do
      conn = log_in_client(conn, client)
      {:ok, _view, html} = live(conn, ~p"/clients/dashboard")

      # Should have SVG icons
      assert html =~ "svg"
      assert html =~ "stroke=\"currentColor\""
      assert html =~ "viewBox=\"0 0 24 24\""
    end

    test "sign out link uses delete method", %{conn: conn, client: client} do
      conn = log_in_client(conn, client)
      {:ok, _view, html} = live(conn, ~p"/clients/dashboard")

      # Check that the log out link uses DELETE method
      assert html =~ "method=\"delete\""
      assert html =~ ~p"/clients/log_out"
    end
  end
end
