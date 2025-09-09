# lib/multi_auth_app_web/live/client_confirmation_live.ex
defmodule MultiAuthAppWeb.ClientConfirmationLive do
  use MultiAuthAppWeb, :live_view

  alias MultiAuthApp.Accounts

  @impl true
  def mount(%{"token" => token}, _session, socket) do
    {:ok,
     socket
     |> assign(:page_title, "Confirm Email")
     |> assign(:token, token)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="mx-auto max-w-sm">
      <div class="text-center mb-8">
        <h2 class="text-2xl font-bold tracking-tight text-gray-900">
          Confirm Email
        </h2>
        <p class="mt-2 text-sm text-gray-600">
          Click below to confirm your email address
        </p>
      </div>

      <form id="confirmation_form" phx-submit="confirm_account">
        <input type="hidden" name="token" value={@token} />

        <button
          type="submit"
          phx-disable-with="Confirming..."
          class="w-full flex justify-center py-2 px-4 border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-indigo-600 hover:bg-indigo-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500"
        >
          Confirm my email
        </button>
      </form>

      <p class="text-center text-sm mt-4">
        <a href="/clients/register" class="font-semibold text-indigo-600 hover:text-indigo-500">
          Register
        </a>
        <span class="mx-2 text-gray-400">|</span>
        <a href="/clients/log_in" class="font-semibold text-indigo-600 hover:text-indigo-500">
          Log in
        </a>
      </p>
    </div>
    """
  end

  @impl true
  def handle_event("confirm_account", %{"token" => token}, socket) do
    case Accounts.confirm_client(token) do
      {:ok, _} ->
        {:noreply,
         socket
         |> put_flash(:info, "Email confirmed successfully.")
         |> push_navigate(to: ~p"/clients/log_in")}

      :error ->
        # If there is a current client and the account was already confirmed,
        # then odds are that the confirmation link was already visited, either
        # by some automation or by the client themselves, so we redirect without
        # a warning message.
        case socket.assigns do
          %{current_client: %{confirmed_at: confirmed_at}} when not is_nil(confirmed_at) ->
            {:noreply, push_navigate(socket, to: ~p"/clients/dashboard")}

          %{} ->
            {:noreply,
             socket
             |> put_flash(:error, "Email confirmation link is invalid or it has expired.")
             |> push_navigate(to: ~p"/")}
        end
    end
  end
end
