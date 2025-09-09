defmodule MultiAuthAppWeb.AdminSessionControllerTest do
  use MultiAuthAppWeb.ConnCase, async: true

  alias MultiAuthApp.Accounts
  import MultiAuthApp.AccountsFixtures

  describe "POST /admin/log_in" do
    setup do
      %{admin: admin_fixture(password: "StrongPassword123!")}
    end

    test "logs in with valid credentials", %{conn: conn, admin: admin} do
      conn =
        post(conn, ~p"/admin/log_in", %{
          "admin" => %{"email" => admin.email, "password" => "StrongPassword123!"}
        })

      assert get_flash(conn, :info) =~ "Welcome back!"
      assert redirected_to(conn) =~ "/admin"
    end

    test "logs in after registration", %{conn: conn, admin: admin} do
      conn =
        post(conn, ~p"/admin/log_in", %{
          "_action" => "registered",
          "admin" => %{"email" => admin.email, "password" => "StrongPassword123!"}
        })

      assert get_flash(conn, :info) =~ "Account created successfully!"
      assert redirected_to(conn) =~ "/admin"
    end

    test "logs in after password update", %{conn: conn, admin: admin} do
      conn =
        post(conn, ~p"/admin/log_in", %{
          "_action" => "password_updated",
          "admin" => %{"email" => admin.email, "password" => "StrongPassword123!"}
        })

      assert get_session(conn, :admin_return_to) == nil
      assert get_flash(conn, :info) =~ "Password updated successfully!"
    end

    test "shows error with invalid credentials", %{conn: conn, admin: admin} do
      conn =
        post(conn, ~p"/admin/log_in", %{
          "admin" => %{"email" => admin.email, "password" => "WrongPassword"}
        })

      assert get_flash(conn, :error) == "Invalid email or password"
      assert redirected_to(conn) == "/admin/log_in"
    end
  end

  describe "DELETE /admin/log_out" do
    test "logs out the admin", %{conn: conn} do
      admin = admin_fixture()
      conn = log_in_admin(conn, admin)

      conn = delete(conn, ~p"/admin/log_out")

      assert get_flash(conn, :info) == "Logged out successfully."
      assert redirected_to(conn) == "/admin/log_in"
      refute get_session(conn, :admin_token)
    end
  end
end
