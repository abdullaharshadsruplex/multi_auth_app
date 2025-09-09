defmodule MultiAuthAppWeb.ClientAuth do
  import Plug.Conn
  import Phoenix.Controller, except: [redirect: 2]
  # For LiveView socket assigns
  import Phoenix.Component, only: [assign_new: 3]
  alias MultiAuthApp.Accounts

  # LiveView on_mount callbacks
  def on_mount(:mount_current_client, _params, session, socket) do
    {:cont, mount_current_client(session, socket)}
  end

  def on_mount(:ensure_authenticated, _params, session, socket) do
    socket = mount_current_client(session, socket)

    if socket.assigns.current_client do
      {:cont, socket}
    else
      {:halt, Phoenix.LiveView.redirect(socket, to: "/clients/log_in")}
    end
  end

  def on_mount(:redirect_if_client_is_authenticated, _params, session, socket) do
    socket = mount_current_client(session, socket)

    if socket.assigns.current_client do
      {:halt, Phoenix.LiveView.redirect(socket, to: "/clients/dashboard")}
    else
      {:cont, socket}
    end
  end

  # Private helper for mounting current client
  defp mount_current_client(session, socket) do
    assign_new(socket, :current_client, fn ->
      get_current_client_from_session(session)
    end)
  end

  defp get_current_client_from_session(session) do
    case session do
      %{"client_token" => client_token} ->
        Accounts.get_client_by_session_token(client_token)

      _ ->
        nil
    end
  end

  # Plug functions for regular HTTP requests
  def log_in_client(conn, client, params \\ %{}) do
    token = Accounts.generate_client_session_token(client)
    client_return_to = get_session(conn, :client_return_to)

    conn
    |> renew_session()
    |> put_token_in_session(token)
    |> maybe_write_remember_me_cookie(token, params)
    |> Phoenix.Controller.redirect(to: client_return_to || "/dashboard")
  end

  defp maybe_write_remember_me_cookie(conn, token, %{"remember_me" => "true"}) do
    put_resp_cookie(conn, "client_remember_me", token, max_age: 5_184_000)
  end

  defp maybe_write_remember_me_cookie(conn, _token, _params) do
    conn
  end

  defp renew_session(conn) do
    conn
    |> configure_session(renew: true)
    |> clear_session()
  end

  def log_out_client(conn) do
    client_token = get_session(conn, :client_token)
    client_token && Accounts.delete_client_session_token(client_token)

    if live_socket_id = get_session(conn, :live_socket_id) do
      MultiAuthAppWeb.Endpoint.broadcast(live_socket_id, "disconnect", %{})
    end

    conn
    |> renew_session()
    |> delete_resp_cookie("client_remember_me")
    |> Phoenix.Controller.redirect(to: "/clients/log_in")
  end

  # Plug to fetch current client for regular HTTP requests
  def fetch_current_client(conn, _opts) do
    {client_token, conn} = ensure_client_token(conn)
    client = client_token && Accounts.get_client_by_session_token(client_token)
    # This uses Plug.Conn.assign/3
    assign(conn, :current_client, client)
  end

  defp ensure_client_token(conn) do
    if token = get_session(conn, :client_token) do
      {token, conn}
    else
      conn = fetch_cookies(conn, signed: ["client_remember_me"])

      if token = conn.cookies["client_remember_me"] do
        {token, put_token_in_session(conn, token)}
      else
        {nil, conn}
      end
    end
  end

  # Plug to redirect if client is authenticated
  def redirect_if_client_is_authenticated(conn, _opts) do
    if conn.assigns[:current_client] do
      conn
      |> Phoenix.Controller.redirect(to: "/clients/dashboard")
      |> halt()
    else
      conn
    end
  end

  # Plug to require authenticated client
  def require_authenticated_client(conn, _opts) do
    if conn.assigns[:current_client] && conn.assigns[:current_client].active do
      conn
    else
      conn
      |> put_flash(:error, "You must log in to access this page.")
      |> maybe_store_return_to()
      |> Phoenix.Controller.redirect(to: "/clients/log_in")
      |> halt()
    end
  end

  defp put_token_in_session(conn, token) do
    conn
    |> put_session(:client_token, token)
    |> put_session(:live_socket_id, "client_sessions:#{Base.url_encode64(token)}")
  end

  defp maybe_store_return_to(%{method: "GET"} = conn) do
    put_session(conn, :client_return_to, current_path(conn))
  end

  defp maybe_store_return_to(conn), do: conn
end
