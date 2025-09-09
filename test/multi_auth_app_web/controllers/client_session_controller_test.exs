defmodule MultiAuthAppWeb.ClientSessionControllerTest do
  use MultiAuthAppWeb.ConnCase, async: true

  alias MultiAuthApp.Accounts
  import MultiAuthApp.AccountsFixtures

  describe "POST /clients/log_in" do
    setup do
      {:ok, client: client_fixture(%{password: "StrongPassword123!"})}
    end

    test "logs in with valid credentials", %{conn: conn, client: client} do
      conn =
        post(conn, ~p"/clients/log_in", %{
          "client" => %{"email" => client.email, "password" => "StrongPassword123!"}
        })

      assert get_flash(conn, :info) =~ "Welcome back!"
      assert redirected_to(conn) =~ "/dashboard"
    end

    test "logs in after registration", %{conn: conn, client: client} do
      conn =
        post(conn, ~p"/clients/log_in", %{
          "_action" => "registered",
          "client" => %{"email" => client.email, "password" => "StrongPassword123!"}
        })

      assert get_flash(conn, :info) =~ "Account created successfully!"
      assert redirected_to(conn) =~ "/dashboard"
    end

    test "logs in after password update", %{conn: conn, client: client} do
      conn =
        post(conn, ~p"/clients/log_in", %{
          "_action" => "password_updated",
          "client" => %{"email" => client.email, "password" => "StrongPassword123!"}
        })

      assert get_session(conn, :client_return_to) == nil
      assert get_flash(conn, :info) =~ "Password updated successfully!"
    end

    test "shows error with invalid credentials", %{conn: conn, client: client} do
      conn =
        post(conn, ~p"/clients/log_in", %{
          "client" => %{"email" => client.email, "password" => "WrongPassword"}
        })

      assert get_flash(conn, :error) == "Invalid email or password"
      assert redirected_to(conn) == "/clients/log_in"
    end
  end

  describe "DELETE /clients/log_out" do
    test "logs out the client", %{conn: conn} do
      client = client_fixture()
      conn = log_in_client(conn, client)

      conn = delete(conn, ~p"/clients/log_out")

      assert get_flash(conn, :info) == "Logged out successfully."
      assert redirected_to(conn) == "/clients/log_in"
      refute get_session(conn, :client_token)
    end
  end
end
