defmodule MultiAuthAppWeb.ClientResetPasswordLive do
  use MultiAuthAppWeb, :live_view
  import MultiAuthAppWeb.CoreComponents

  alias MultiAuthApp.Accounts

  def render(assigns) do
    ~H"""
    <div class="mx-auto max-w-sm">
      <.header class="text-center">Reset Password</.header>

      <.simple_form
        for={@form}
        id="reset_password_form"
        phx-submit="reset_password"
        phx-change="validate"
      >
        <.input field={@form[:password]} type="password" label="New password" />
        <.input
          field={@form[:password_confirmation]}
          type="password"
          label="Confirm new password"
        />
        <:actions>
          <.button phx-disable-with="Resetting..." class="w-full">Reset Password</.button>
        </:actions>
      </.simple_form>
    </div>
    """
  end

  def mount(%{"token" => token}, _session, socket) do
    if client = Accounts.get_client_by_reset_password_token(token) do
      changeset = Accounts.change_client_password(client)
      {:ok, assign(socket, client: client, token: token, form: to_form(changeset))}
    else
      {:ok,
       socket
       |> put_flash(:error, "Reset password link is invalid or it has expired.")
       |> Phoenix.LiveView.redirect(to: "/")}
    end
  end

  def handle_event("validate", %{"client" => client_params}, socket) do
    changeset = Accounts.change_client_password(socket.assigns.client, client_params)
    {:noreply, assign(socket, form: to_form(Map.put(changeset, :action, :validate)))}
  end

  def handle_event("reset_password", %{"client" => client_params}, socket) do
    case Accounts.reset_client_password(socket.assigns.client, client_params) do
      {:ok, _} ->
        {:noreply,
         socket
         |> put_flash(:info, "Password reset successfully.")
         |> Phoenix.LiveView.redirect(to: "/log_in")}

      {:error, changeset} ->
        {:noreply, assign(socket, form: to_form(changeset))}
    end
  end
end
