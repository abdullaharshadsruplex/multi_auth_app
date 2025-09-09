# lib/multi_auth_app_web/live/client_settings_live.ex
defmodule MultiAuthAppWeb.ClientSettingsLive do
  use MultiAuthAppWeb, :live_view

  import MultiAuthAppWeb.CoreComponents
  alias MultiAuthApp.Accounts

  @impl true
  def mount(%{"token" => token}, _session, socket) do
    socket =
      case Accounts.update_client_email(socket.assigns.current_client, token) do
        :ok ->
          put_flash(socket, :info, "Email changed successfully.")

        :error ->
          put_flash(socket, :error, "Email change link is invalid or it has expired.")
      end

    {:ok, push_navigate(socket, to: ~p"/clients/settings")}
  end

  def mount(_params, _session, socket) do
    client = socket.assigns.current_client
    email_changeset = Accounts.change_client_email(client)
    password_changeset = Accounts.change_client_password(client)

    socket =
      socket
      |> assign(:current_password, nil)
      |> assign(:email_form_current_password, nil)
      |> assign(:current_email, client.email)
      |> assign(:page_title, "Settings")
      |> assign(:email_form, to_form(email_changeset))
      |> assign(:password_form, to_form(password_changeset))
      |> assign(:trigger_submit, false)

    {:ok, socket}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
      <div class="mx-auto max-w-3xl">
        <.header>
          Account Settings
          <:subtitle>Manage your account email address and password</:subtitle>
        </.header>

        <div class="space-y-12 divide-y divide-gray-200">
          <!-- Email Section -->
          <div>
            <div class="mt-6 grid grid-cols-1 gap-y-6 gap-x-4 sm:grid-cols-6">
              <div class="sm:col-span-6">
                <h2 class="text-lg font-medium leading-6 text-gray-900">Email Address</h2>
                <p class="mt-1 text-sm text-gray-500">
                  Update your email address. We'll send a confirmation to your new email.
                </p>
              </div>
            </div>

            <.form
              for={@email_form}
              id="email_form"
              phx-submit="update_email"
              phx-change="validate_email"
              class="mt-6"
            >
              <div class="grid grid-cols-1 gap-y-6 gap-x-4 sm:grid-cols-6">
                <div class="sm:col-span-4">
                  <.input
                    field={@email_form[:email]}
                    type="email"
                    label="New email address"
                    value={@current_email}
                  />
                </div>

                <div class="sm:col-span-4">
                  <.input
                    field={@email_form[:current_password]}
                    name="current_password"
                    id="current_password_for_email"
                    type="password"
                    label="Current password"
                    value={@email_form_current_password}
                  />
                </div>
              </div>

              <div class="mt-6">
                <.button
                  phx-disable-with="Updating..."
                  class="w-full sm:w-auto"
                >
                  Update email
                </.button>
              </div>
            </.form>
          </div>

    <!-- Password Section -->
          <div class="pt-12">
            <div class="grid grid-cols-1 gap-y-6 gap-x-4 sm:grid-cols-6">
              <div class="sm:col-span-6">
                <h2 class="text-lg font-medium leading-6 text-gray-900">Password</h2>
                <p class="mt-1 text-sm text-gray-500">
                  Update your password to keep your account secure.
                </p>
              </div>
            </div>

            <.form
              for={@password_form}
              id="password_form"
              action={~p"/clients/log_in?_action=password_updated"}
              method="post"
              phx-change="validate_password"
              phx-submit="update_password"
              phx-trigger-action={@trigger_submit}
              class="mt-6"
            >
              <div class="grid grid-cols-1 gap-y-6 gap-x-4 sm:grid-cols-6">
                <div class="sm:col-span-4">
                  <.input
                    field={@password_form[:email]}
                    type="hidden"
                    value={@current_email}
                  />

                  <.input
                    field={@password_form[:password]}
                    type="password"
                    label="New password"
                  />
                </div>

                <div class="sm:col-span-4">
                  <.input
                    field={@password_form[:password_confirmation]}
                    type="password"
                    label="Confirm new password"
                  />
                </div>

                <div class="sm:col-span-4">
                  <.input
                    field={@password_form[:current_password]}
                    name="current_password"
                    type="password"
                    label="Current password"
                    id="current_password_for_password"
                    value={@current_password}
                  />
                </div>
              </div>

              <div class="mt-6">
                <.button
                  phx-disable-with="Updating..."
                  class="w-full sm:w-auto"
                >
                  Update password
                </.button>
              </div>
            </.form>
          </div>

    <!-- Account Actions Section -->
          <div class="pt-12">
            <div class="grid grid-cols-1 gap-y-6 gap-x-4 sm:grid-cols-6">
              <div class="sm:col-span-6">
                <h2 class="text-lg font-medium leading-6 text-gray-900">Account Actions</h2>
                <p class="mt-1 text-sm text-gray-500">
                  Additional account management options.
                </p>
              </div>
            </div>

            <div class="mt-6 space-y-4">
              <!-- Resend confirmation email -->
              <div class="flex items-center justify-between py-4 border-b border-gray-200">
                <div>
                  <h3 class="text-sm font-medium text-gray-900">Email Confirmation</h3>
                  <p class="text-sm text-gray-500">
                    <%= if @current_client.confirmed_at do %>
                      Your email was confirmed on {Calendar.strftime(
                        @current_client.confirmed_at,
                        "%B %d, %Y"
                      )}
                    <% else %>
                      Your email is not yet confirmed
                    <% end %>
                  </p>
                </div>
                <%= unless @current_client.confirmed_at do %>
                  <.link
                    href={~p"/clients/confirm"}
                    class="text-sm font-medium text-indigo-600 hover:text-indigo-500"
                  >
                    Resend confirmation email
                  </.link>
                <% end %>
              </div>

    <!-- Return to dashboard -->
              <div class="flex items-center justify-between py-4">
                <div>
                  <h3 class="text-sm font-medium text-gray-900">Dashboard</h3>
                  <p class="text-sm text-gray-500">Return to your main dashboard</p>
                </div>
                <.link
                  href={~p"/clients/dashboard"}
                  class="text-sm font-medium text-indigo-600 hover:text-indigo-500"
                >
                  Go to Dashboard →
                </.link>
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>
    """
  end

  @impl true
  def handle_event("validate_email", params, socket) do
    %{"current_password" => password, "client" => client_params} = params

    email_form =
      socket.assigns.current_client
      |> Accounts.change_client_email(client_params)
      |> Map.put(:action, :validate)
      |> to_form()

    {:noreply, assign(socket, email_form: email_form, email_form_current_password: password)}
  end

  def handle_event("update_email", params, socket) do
    %{"current_password" => password, "client" => client_params} = params
    client = socket.assigns.current_client

    case Accounts.apply_client_email(client, password, client_params) do
      {:ok, applied_client} ->
        Accounts.deliver_client_update_email_instructions(
          applied_client,
          client.email,
          &url(~p"/clients/settings/confirm_email/#{&1}")
        )

        info = "A link to confirm your email change has been sent to the new address."
        {:noreply, put_flash(socket, :info, info)}

      {:error, changeset} ->
        {:noreply, assign(socket, :email_form, to_form(Map.put(changeset, :action, :insert)))}
    end
  end

  def handle_event("validate_password", params, socket) do
    %{"current_password" => password, "client" => client_params} = params

    password_form =
      socket.assigns.current_client
      |> Accounts.change_client_password(client_params)
      |> Map.put(:action, :validate)
      |> to_form()

    {:noreply, assign(socket, password_form: password_form, current_password: password)}
  end

  def handle_event("update_password", params, socket) do
    %{"current_password" => password, "client" => client_params} = params
    client = socket.assigns.current_client

    case Accounts.update_client_password(client, password, client_params) do
      {:ok, client} ->
        password_form =
          client
          |> Accounts.change_client_password(client_params)
          |> to_form()

        {:noreply, assign(socket, trigger_submit: true, password_form: password_form)}

      {:error, changeset} ->
        {:noreply, assign(socket, password_form: to_form(changeset))}
    end
  end
end
