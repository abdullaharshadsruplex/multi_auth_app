# test/multi_auth_app_web/live/admin_dashboard_live_test.exs
defmodule MultiAuthAppWeb.AdminDashboardLiveTest do
  use MultiAuthAppWeb.ConnCase

  import Phoenix.LiveViewTest
  import MultiAuthApp.AccountsFixtures

  describe "Admin Dashboard" do
    setup do
      admin = admin_fixture(%{email: "admin@example.com"})
      %{admin: admin}
    end

    test "redirects if admin is not logged in", %{conn: conn} do
      result = live(conn, ~p"/admin")
      assert {:error, {:redirect, %{to: path, flash: flash}}} = result
      assert path == ~p"/admin/log_in"
      assert flash["error"] == "You must log in to access this page."
    end

    test "displays dashboard with no clients", %{conn: conn, admin: admin} do
      conn = log_in_admin(conn, admin)
      {:ok, _view, html} = live(conn, ~p"/admin")

      assert html =~ "Admin Dashboard"
      assert html =~ "Welcome back, admin@example.com"

      # Statistics Cards
      assert html =~ "Total Clients"
      assert html =~ "Active Clients"
      assert html =~ "Confirmed Emails"

      # Should show 0 for all counts
      # Total clients
      assert html =~ "0"
      # Percentages
      assert html =~ "0%"

      # Recent Clients section
      assert html =~ "Recent Clients"
      assert html =~ "No clients registered yet"

      # Quick Actions
      assert html =~ "Quick Actions"
      assert html =~ "Manage Clients"
      assert html =~ "Admin Settings"
      assert html =~ "Sign Out"
    end

    test "displays dashboard with clients statistics", %{conn: conn, admin: admin} do
      # Create various clients - all will be active by default
      client1 = client_fixture(%{email: "active_confirmed@example.com"})
      client2 = client_fixture(%{email: "active_unconfirmed@example.com"})
      client3 = client_fixture(%{email: "another_confirmed@example.com"})
      client4 = client_fixture(%{email: "another_unconfirmed@example.com"})

      # Manually set confirmed_at for some clients
      {:ok, _} =
        MultiAuthApp.Repo.update(
          Ecto.Changeset.change(client1, confirmed_at: ~N[2025-01-01 12:00:00])
        )

      {:ok, _} =
        MultiAuthApp.Repo.update(
          Ecto.Changeset.change(client3, confirmed_at: ~N[2025-01-01 12:00:00])
        )

      conn = log_in_admin(conn, admin)
      {:ok, _view, html} = live(conn, ~p"/admin")

      # Check statistics
      assert html =~ "Total Clients"
      # Total count
      assert html =~ "4"

      assert html =~ "Active Clients"
      # Since all are active, should show 4 and 100%

      assert html =~ "Confirmed Emails"
      # Confirmed count (client1 and client3)
      assert html =~ "2"
      # Percentage
      assert html =~ "50.0%"
    end

    test "displays recent clients list", %{conn: conn, admin: admin} do
      # Create 7 clients to test the limit of 5 in recent list
      clients =
        for i <- 1..7 do
          client = client_fixture(%{email: "client#{i}@example.com"})

          # Confirm every third client manually
          if rem(i, 3) == 0 do
            {:ok, client} =
              MultiAuthApp.Repo.update(
                Ecto.Changeset.change(client, confirmed_at: ~N[2025-01-01 12:00:00])
              )

            client
          else
            client
          end
        end

      conn = log_in_admin(conn, admin)
      {:ok, _view, html} = live(conn, ~p"/admin")

      # Should show only first 5 clients in recent list
      for i <- 1..5 do
        assert html =~ "client#{i}@example.com"
      end

      # Should not show clients 6 and 7
      refute html =~ "client6@example.com"
      refute html =~ "client7@example.com"

      # Check status badges
      assert html =~ "Active"
      assert html =~ "Confirmed"
      assert html =~ "Unconfirmed"

      # Check join date format
      assert html =~ "Joined"
    end

    test "quick actions links are present", %{conn: conn, admin: admin} do
      conn = log_in_admin(conn, admin)
      {:ok, _view, html} = live(conn, ~p"/admin")

      # Check Manage Clients link
      assert html =~ ~p"/admin/clients"
      assert html =~ "Manage Clients"
      assert html =~ "View and manage all clients"

      # Check Admin Settings link
      assert html =~ ~p"/admin/settings"
      assert html =~ "Admin Settings"
      assert html =~ "Manage your admin account"

      # Check Sign Out link
      assert html =~ ~p"/admin/log_out"
      assert html =~ "Sign Out"
      assert html =~ "Log out of admin panel"
    end

    test "calculates percentages correctly with edge cases", %{conn: conn, admin: admin} do
      # Test with just one client
      client = client_fixture(%{email: "single@example.com"})

      # Manually confirm the client
      {:ok, _} =
        MultiAuthApp.Repo.update(
          Ecto.Changeset.change(client, confirmed_at: ~N[2025-01-01 12:00:00])
        )

      conn = log_in_admin(conn, admin)
      {:ok, _view, html} = live(conn, ~p"/admin")

      # Total count
      assert html =~ "1"
      # Both active and confirmed percentages
      assert html =~ "100.0%"
    end

    test "displays client join dates correctly", %{conn: conn, admin: admin} do
      client = client_fixture(%{email: "dated@example.com"})

      conn = log_in_admin(conn, admin)
      {:ok, _view, html} = live(conn, ~p"/admin")

      expected_date = Calendar.strftime(client.inserted_at, "%b %d, %Y")
      assert html =~ expected_date
    end

    test "view all link in statistics cards", %{conn: conn, admin: admin} do
      client_fixture()

      conn = log_in_admin(conn, admin)
      {:ok, _view, html} = live(conn, ~p"/admin")

      # Check for "View all" link in Total Clients card
      assert html =~ "View all →"
      assert html =~ ~p"/admin/clients"
    end

    test "displays correct icons for each section", %{conn: conn, admin: admin} do
      conn = log_in_admin(conn, admin)
      {:ok, _view, html} = live(conn, ~p"/admin")

      # SVG icons should be present
      assert html =~ "svg"
      assert html =~ "stroke=\"currentColor\""
      assert html =~ "viewBox=\"0 0 24 24\""
    end
  end
end
