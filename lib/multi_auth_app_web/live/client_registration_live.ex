defmodule MultiAuthAppWeb.ClientRegistrationLive do
  use MultiAuthAppWeb, :live_view
  import MultiAuthAppWeb.CoreComponents

  alias MultiAuthApp.Accounts
  alias MultiAuthApp.Accounts.Client

  def render(assigns) do
    ~H"""
    <div class="mx-auto max-w-sm">
      <.header class="text-center">
        Register for an account
        <:subtitle>
          Already registered?
          <.link navigate={~p"/clients/log_in"} class="font-semibold text-brand hover:underline">
            Log in
          </.link>
          to your account now.
        </:subtitle>
      </.header>

      <.simple_form for={@form} id="registration_form" phx-submit="save" phx-change="validate">
        <.input field={@form[:email]} type="email" label="Email" />
        <.input field={@form[:password]} type="password" label="Password" />

        <:actions>
          <.button phx-disable-with="Creating account..." class="w-full">Create an account</.button>
        </:actions>
      </.simple_form>
    </div>
    """
  end

  def mount(_params, _session, socket) do
    changeset = Accounts.change_client_registration(%Client{})
    {:ok, assign(socket, form: to_form(changeset))}
  end

  def handle_event("validate", %{"client" => client_params}, socket) do
    changeset = Accounts.change_client_registration(%Client{}, client_params)
    {:noreply, assign(socket, form: to_form(Map.put(changeset, :action, :validate)))}
  end

  def handle_event("save", %{"client" => client_params}, socket) do
    case Accounts.register_client(client_params) do
      {:ok, _client} ->
        {:noreply,
         socket
         |> put_flash(:info, "Account created successfully!")
         |> Phoenix.LiveView.redirect(to: "/clients/log_in")}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign(socket, form: to_form(changeset))}
    end
  end
end
