# lib/multi_auth_app_web/live/client_confirmation_instructions_live.ex
defmodule MultiAuthAppWeb.ClientConfirmationInstructionsLive do
  use MultiAuthAppWeb, :live_view

  alias MultiAuthApp.Accounts

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:page_title, "Resend Confirmation Instructions")
     |> assign(:email, "")}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="mx-auto max-w-sm">
      <div class="text-center mb-8">
        <h2 class="text-2xl font-bold tracking-tight text-gray-900">
          Resend confirmation instructions
        </h2>
        <p class="mt-2 text-sm text-gray-600">
          We'll send a new confirmation link to your email
        </p>
      </div>

      <form id="resend_confirmation_form" phx-submit="send_instructions">
        <div class="space-y-4">
          <div>
            <label for="email" class="block text-sm font-medium text-gray-700">
              Email
            </label>
            <input
              type="email"
              name="email"
              id="email"
              value={@email}
              required
              class="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
              phx-change="update_email"
            />
          </div>

          <div>
            <button
              type="submit"
              phx-disable-with="Sending..."
              class="w-full flex justify-center py-2 px-4 border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-indigo-600 hover:bg-indigo-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500"
            >
              Resend confirmation instructions
            </button>
          </div>
        </div>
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
  def handle_event("update_email", %{"email" => email}, socket) do
    {:noreply, assign(socket, :email, email)}
  end

  @impl true
  def handle_event("send_instructions", %{"email" => email}, socket) do
    if client = Accounts.get_client_by_email(email) do
      Accounts.deliver_client_confirmation_instructions(
        client,
        &url(~p"/clients/confirm/#{&1}")
      )
    end

    info =
      "If your email is in our system and it has not been confirmed yet, you will receive an email with instructions shortly."

    {:noreply,
     socket
     |> put_flash(:info, info)
     |> push_navigate(to: ~p"/")}
  end
end
