# lib/multi_auth_app_web/live/admin_login_live.ex
defmodule MultiAuthAppWeb.AdminLoginLive do
  use MultiAuthAppWeb, :live_view

  import MultiAuthAppWeb.CoreComponents

  @impl true
  def mount(_params, _session, socket) do
    email = Phoenix.Flash.get(socket.assigns.flash, :email) || ""
    form = to_form(%{"email" => email}, as: "admin")

    {:ok,
     socket
     |> assign(:page_title, "Admin Login")
     |> assign(:form, form)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="mx-auto max-w-sm">
      <.header class="text-center">
        Admin Login
        <:subtitle>Access the admin dashboard</:subtitle>
      </.header>

      <.simple_form for={@form} id="login_form" action={~p"/admin/log_in"} phx-update="ignore">
        <.input field={@form[:email]} type="email" label="Email"/>
        <.input field={@form[:password]} type="password" label="Password"/>

        <:actions>
          <.input field={@form[:remember_me]} type="checkbox" label="Keep me logged in" />
          <.link href={~p"/"} class="text-sm font-semibold">
            Forgot your password?
          </.link>
        </:actions>
        <:actions>
          <.button phx-disable-with="Logging in..." class="w-full">
            Log in <span aria-hidden="true">→</span>
          </.button>
        </:actions>
      </.simple_form>
    </div>
    """
  end
end
