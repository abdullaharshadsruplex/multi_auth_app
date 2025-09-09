# lib/multi_auth_app_web/live/admin_settings_live.ex
defmodule MultiAuthAppWeb.AdminSettingsLive do
  use MultiAuthAppWeb, :live_view

  import MultiAuthAppWeb.CoreComponents
  alias MultiAuthApp.Accounts

  @impl true
  def mount(%{"token" => token}, _session, socket) do
    socket =
      case Accounts.update_admin_email(socket.assigns.current_admin, token) do
        :ok ->
          put_flash(socket, :info, "Email changed successfully.")

        :error ->
          put_flash(socket, :error, "Email change link is invalid or it has expired.")
      end

    {:ok, push_navigate(socket, to: ~p"/admin/settings")}
  end

  def mount(_params, _session, socket) do
    admin = socket.assigns.current_admin
    email_changeset = Accounts.change_admin_email(admin)
    password_changeset = Accounts.change_admin_password(admin)

    socket =
      socket
      |> assign(:current_password, nil)
      |> assign(:email_form_current_password, nil)
      |> assign(:current_email, admin.email)
      |> assign(:page_title, "Admin Settings")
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
          Admin Account Settings
          <:subtitle>Manage your admin email address and password</:subtitle>
          <:actions>
            <.link
              navigate={~p"/admin"}
              class="text-sm font-semibold text-gray-600 hover:text-gray-900"
            >
              ← Back to Dashboard
            </.link>
          </:actions>
        </.header>

        <div class="space-y-12 divide-y divide-gray-200">
          <!-- Email Section -->
          <div>
            <div class="mt-6 grid grid-cols-1 gap-y-6 gap-x-4 sm:grid-cols-6">
              <div class="sm:col-span-6">
                <h2 class="text-lg font-medium leading-6 text-gray-900">Email Address</h2>
                <p class="mt-1 text-sm text-gray-500">
                  Update your admin email address. We'll send a confirmation to your new email.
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
                  Update your admin password to keep your account secure.
                </p>
              </div>
            </div>

            <.form
              for={@password_form}
              id="password_form"
              action={~p"/admin/log_in?_action=password_updated"}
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
                  Additional admin account management options.
                </p>
              </div>
            </div>

            <div class="mt-6 space-y-4">
              <!-- Email confirmation status -->
              <div class="flex items-center justify-between py-4 border-b border-gray-200">
                <div>
                  <h3 class="text-sm font-medium text-gray-900">Email Confirmation</h3>
                  <p class="text-sm text-gray-500">
                    <%= if @current_admin.confirmed_at do %>
                      Your email was confirmed on {Calendar.strftime(
                        @current_admin.confirmed_at,
                        "%B %d, %Y"
                      )}
                    <% else %>
                      Your email is not yet confirmed
                    <% end %>
                  </p>
                </div>
                <%= unless @current_admin.confirmed_at do %>
                  <.link
                    href={~p"/"}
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
                  <p class="text-sm text-gray-500">Return to the admin dashboard</p>
                </div>
                <.link
                  href={~p"/admin"}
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
    %{"current_password" => password, "admin" => admin_params} = params

    email_form =
      socket.assigns.current_admin
      |> Accounts.change_admin_email(admin_params)
      |> Map.put(:action, :validate)
      |> to_form()

    {:noreply, assign(socket, email_form: email_form, email_form_current_password: password)}
  end

  def handle_event("update_email", params, socket) do
    %{"current_password" => password, "admin" => admin_params} = params
    admin = socket.assigns.current_admin

    case Accounts.apply_admin_email(admin, password, admin_params) do
      {:ok, applied_admin} ->
        Accounts.deliver_admin_update_email_instructions(
          applied_admin,
          admin.email,
          &url(~p"/admin/settings/confirm_email/#{&1}")
        )

        info = "A link to confirm your email change has been sent to the new address."
        {:noreply, put_flash(socket, :info, info)}

      {:error, changeset} ->
        {:noreply, assign(socket, :email_form, to_form(Map.put(changeset, :action, :insert)))}
    end
  end

  def handle_event("validate_password", params, socket) do
    %{"current_password" => password, "admin" => admin_params} = params

    password_form =
      socket.assigns.current_admin
      |> Accounts.change_admin_password(admin_params)
      |> Map.put(:action, :validate)
      |> to_form()

    {:noreply, assign(socket, password_form: password_form, current_password: password)}
  end

  def handle_event("update_password", params, socket) do
    %{"current_password" => password, "admin" => admin_params} = params
    admin = socket.assigns.current_admin

    case Accounts.update_admin_password(admin, password, admin_params) do
      {:ok, admin} ->
        password_form =
          admin
          |> Accounts.change_admin_password(admin_params)
          |> to_form()

        {:noreply, assign(socket, trigger_submit: true, password_form: password_form)}

      {:error, changeset} ->
        {:noreply, assign(socket, password_form: to_form(changeset))}
    end
  end
end
