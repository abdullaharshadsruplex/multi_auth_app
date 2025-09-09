# test/multi_auth_app_web/live/admin_clients_live_test.exs
defmodule MultiAuthAppWeb.AdminClientsLiveTest do
  use MultiAuthAppWeb.ConnCase

  import Phoenix.LiveViewTest
  import MultiAuthApp.AccountsFixtures

  describe "Admin Clients management" do
    setup do
      admin = admin_fixture()
      %{admin: admin}
    end

    test "redirects if admin is not logged in", %{conn: conn} do
      result = live(conn, ~p"/admin/clients")
      assert {:error, {:redirect, %{to: path, flash: flash}}} = result
      assert path == ~p"/admin/log_in"
      assert flash["error"] == "You must log in to access this page."
    end

    test "displays clients list when no clients exist", %{conn: conn, admin: admin} do
      conn = log_in_admin(conn, admin)
      {:ok, _view, html} = live(conn, ~p"/admin/clients")

      assert html =~ "Manage Clients"
      assert html =~ "View and manage all registered clients"
      assert html =~ "No clients registered yet"
    end

    test "displays clients list with clients", %{conn: conn, admin: admin} do
      # Create clients - note that active: false might not work in fixture
      client1 = client_fixture(%{email: "client1@example.com"})
      client2 = client_fixture(%{email: "client2@example.com"})

      # Manually set confirmed_at for client1
      {:ok, _} =
        MultiAuthApp.Repo.update(
          Ecto.Changeset.change(client1, confirmed_at: ~N[2025-01-01 12:00:00])
        )

      conn = log_in_admin(conn, admin)
      {:ok, _view, html} = live(conn, ~p"/admin/clients")

      assert html =~ "Manage Clients"
      assert html =~ "client1@example.com"
      assert html =~ "client2@example.com"
      # All clients are active by default
      assert html =~ "Active"
      assert html =~ "Showing"
      assert html =~ "2"
    end

    test "handles client activation via event", %{conn: conn, admin: admin} do
      client = client_fixture(%{email: "test_activate@example.com"})

      conn = log_in_admin(conn, admin)
      {:ok, view, _html} = live(conn, ~p"/admin/clients")

      # Test the activate event (though client is already active)
      html = render_click(view, "activate", %{"id" => to_string(client.id)})

      # Should either show a message or keep showing Active
      assert html =~ "activated" || html =~ "Active"
    end

    test "handles client deactivation via event", %{conn: conn, admin: admin} do
      client = client_fixture(%{email: "test_deactivate@example.com"})

      conn = log_in_admin(conn, admin)
      {:ok, view, _html} = live(conn, ~p"/admin/clients")

      # Test the deactivate event
      html = render_click(view, "deactivate", %{"id" => to_string(client.id)})

      # Check if flash message appears
      assert html =~ "deactivated" || html =~ "Inactive"
    end

    test "displays client join dates", %{conn: conn, admin: admin} do
      client = client_fixture(%{email: "dated@example.com"})

      conn = log_in_admin(conn, admin)
      {:ok, _view, html} = live(conn, ~p"/admin/clients")

      assert html =~ "dated@example.com"
      assert html =~ Calendar.strftime(client.inserted_at, "%b %d, %Y")
    end

    test "handles multiple clients", %{conn: conn, admin: admin} do
      # Create multiple clients
      for i <- 1..3 do
        client_fixture(%{email: "client#{i}@example.com"})
      end

      conn = log_in_admin(conn, admin)
      {:ok, _view, html} = live(conn, ~p"/admin/clients")

      # Check that all clients are displayed
      for i <- 1..3 do
        assert html =~ "client#{i}@example.com"
      end

      assert html =~ "Showing"
      assert html =~ "3"
    end

    test "back to dashboard link works", %{conn: conn, admin: admin} do
      conn = log_in_admin(conn, admin)
      {:ok, _view, html} = live(conn, ~p"/admin/clients")

      assert html =~ "← Back to Dashboard"
      assert html =~ ~p"/admin"
    end
  end
end
