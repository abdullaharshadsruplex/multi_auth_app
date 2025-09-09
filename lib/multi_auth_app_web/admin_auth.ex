# lib/multi_auth_app_web/admin_auth.ex
defmodule MultiAuthAppWeb.AdminAuth do
  import Plug.Conn
  import Phoenix.Controller
  import Phoenix.Component, only: [assign_new: 3]
  alias MultiAuthApp.Accounts

  # LiveView on_mount callbacks
  def on_mount(:mount_current_admin, _params, session, socket) do
    {:cont, mount_current_admin(session, socket)}
  end

  def on_mount(:ensure_authenticated, _params, session, socket) do
    socket = mount_current_admin(session, socket)

    if socket.assigns.current_admin do
      {:cont, socket}
    else
      {:halt, Phoenix.LiveView.redirect(socket, to: "/admin/log_in")}
    end
  end

  def on_mount(:redirect_if_admin_is_authenticated, _params, session, socket) do
    socket = mount_current_admin(session, socket)

    if socket.assigns.current_admin do
      {:halt, Phoenix.LiveView.redirect(socket, to: "/admin")}
    else
      {:cont, socket}
    end
  end

  # Private helper for mounting current admin
  defp mount_current_admin(session, socket) do
    assign_new(socket, :current_admin, fn ->
      get_current_admin_from_session(session)
    end)
  end

  defp get_current_admin_from_session(session) do
    case session do
      %{"admin_token" => admin_token} ->
        Accounts.get_admin_by_session_token(admin_token)

      _ ->
        nil
    end
  end

  # Plug functions for regular HTTP requests
  def log_in_admin(conn, admin, params \\ %{}) do
    token = Accounts.generate_admin_session_token(admin)
    admin_return_to = get_session(conn, :admin_return_to)

    conn
    |> renew_session()
    |> put_token_in_session(token)
    |> maybe_write_remember_me_cookie(token, params)
    |> Phoenix.Controller.redirect(to: admin_return_to || "/admin")
  end

  defp maybe_write_remember_me_cookie(conn, token, %{"remember_me" => "true"}) do
    put_resp_cookie(conn, "admin_remember_me", token, max_age: 5_184_000)
  end

  defp maybe_write_remember_me_cookie(conn, _token, _params) do
    conn
  end

  defp renew_session(conn) do
    conn
    |> configure_session(renew: true)
    |> clear_session()
  end

  def log_out_admin(conn) do
    admin_token = get_session(conn, :admin_token)
    admin_token && Accounts.delete_admin_session_token(admin_token)

    if live_socket_id = get_session(conn, :live_socket_id) do
      MultiAuthAppWeb.Endpoint.broadcast(live_socket_id, "disconnect", %{})
    end

    conn
    |> renew_session()
    |> delete_resp_cookie("admin_remember_me")
    |> Phoenix.Controller.redirect(to: "/admin/log_in")
  end

  # Plug to fetch current admin for regular HTTP requests
  def fetch_current_admin(conn, _opts) do
    {admin_token, conn} = ensure_admin_token(conn)
    admin = admin_token && Accounts.get_admin_by_session_token(admin_token)
    assign(conn, :current_admin, admin)
  end

  defp ensure_admin_token(conn) do
    if token = get_session(conn, :admin_token) do
      {token, conn}
    else
      conn = fetch_cookies(conn, signed: ["admin_remember_me"])

      if token = conn.cookies["admin_remember_me"] do
        {token, put_token_in_session(conn, token)}
      else
        {nil, conn}
      end
    end
  end

  # Plug to redirect if admin is authenticated
  def redirect_if_admin_is_authenticated(conn, _opts) do
    if conn.assigns[:current_admin] do
      conn
      |> Phoenix.Controller.redirect(to: "/admin")
      |> halt()
    else
      conn
    end
  end

  # Plug to require authenticated admin
  def require_authenticated_admin(conn, _opts) do
    if conn.assigns[:current_admin] do
      conn
    else
      conn
      |> put_flash(:error, "You must log in to access this page.")
      |> maybe_store_return_to()
      |> Phoenix.Controller.redirect(to: "/admin/log_in")
      |> halt()
    end
  end

  defp put_token_in_session(conn, token) do
    conn
    |> put_session(:admin_token, token)
    |> put_session(:live_socket_id, "admin_sessions:#{Base.url_encode64(token)}")
  end

  defp maybe_store_return_to(%{method: "GET"} = conn) do
    put_session(conn, :admin_return_to, current_path(conn))
  end

  defp maybe_store_return_to(conn), do: conn
end
