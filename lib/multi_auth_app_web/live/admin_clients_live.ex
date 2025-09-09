# lib/multi_auth_app_web/live/admin_clients_live.ex
defmodule MultiAuthAppWeb.AdminClientsLive do
  use MultiAuthAppWeb, :live_view

  import MultiAuthAppWeb.CoreComponents
  alias MultiAuthApp.Accounts

  @impl true
  def mount(_params, _session, socket) do
    clients = Accounts.list_clients()

    {:ok,
     socket
     |> assign(:page_title, "Manage Clients")
     |> assign(:clients, clients)
     |> stream(:clients, clients)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
      <div class="mx-auto max-w-6xl">
        <.header>
          Manage Clients
          <:subtitle>View and manage all registered clients</:subtitle>
          <:actions>
            <.link
              navigate={~p"/admin"}
              class="text-sm font-semibold text-gray-600 hover:text-gray-900"
            >
              ← Back to Dashboard
            </.link>
          </:actions>
        </.header>

        <div class="mt-8 flex flex-col">
          <div class="-my-2 -mx-4 overflow-x-auto sm:-mx-6 lg:-mx-8">
            <div class="inline-block min-w-full py-2 align-middle md:px-6 lg:px-8">
              <div class="overflow-hidden shadow ring-1 ring-black ring-opacity-5 md:rounded-lg">
                <table class="min-w-full divide-y divide-gray-300">
                  <thead class="bg-gray-50">
                    <tr>
                      <th
                        scope="col"
                        class="px-3 py-3.5 text-left text-sm font-semibold text-gray-900"
                      >
                        Email
                      </th>
                      <th
                        scope="col"
                        class="px-3 py-3.5 text-left text-sm font-semibold text-gray-900"
                      >
                        Status
                      </th>
                      <th
                        scope="col"
                        class="px-3 py-3.5 text-left text-sm font-semibold text-gray-900"
                      >
                        Email Confirmed
                      </th>
                      <th
                        scope="col"
                        class="px-3 py-3.5 text-left text-sm font-semibold text-gray-900"
                      >
                        Joined
                      </th>
                      <th scope="col" class="relative py-3.5 pl-3 pr-4 sm:pr-6">
                        <span class="sr-only">Actions</span>
                      </th>
                    </tr>
                  </thead>
                  <tbody class="divide-y divide-gray-200 bg-white">
                    <tr :for={{id, client} <- @streams.clients} id={id}>
                      <td class="whitespace-nowrap px-3 py-4 text-sm text-gray-900">
                        {client.email}
                      </td>
                      <td class="whitespace-nowrap px-3 py-4 text-sm">
                        <%= if client.active do %>
                          <span class="inline-flex rounded-full bg-green-100 px-2 text-xs font-semibold leading-5 text-green-800">
                            Active
                          </span>
                        <% else %>
                          <span class="inline-flex rounded-full bg-red-100 px-2 text-xs font-semibold leading-5 text-red-800">
                            Inactive
                          </span>
                        <% end %>
                      </td>
                      <td class="whitespace-nowrap px-3 py-4 text-sm text-gray-500">
                        <%= if client.confirmed_at do %>
                          <span class="inline-flex rounded-full bg-blue-100 px-2 text-xs font-semibold leading-5 text-blue-800">
                            {Calendar.strftime(client.confirmed_at, "%b %d, %Y")}
                          </span>
                        <% else %>
                          <span class="inline-flex rounded-full bg-yellow-100 px-2 text-xs font-semibold leading-5 text-yellow-800">
                            Unconfirmed
                          </span>
                        <% end %>
                      </td>
                      <td class="whitespace-nowrap px-3 py-4 text-sm text-gray-500">
                        {Calendar.strftime(client.inserted_at, "%b %d, %Y")}
                      </td>
                      <td class="relative whitespace-nowrap py-4 pl-3 pr-4 text-right text-sm font-medium sm:pr-6">
                        <%= if client.active do %>
                          <button
                            phx-click="deactivate"
                            phx-value-id={client.id}
                            data-confirm="Are you sure you want to deactivate this client?"
                            class="text-red-600 hover:text-red-900"
                          >
                            Deactivate
                          </button>
                        <% else %>
                          <button
                            phx-click="activate"
                            phx-value-id={client.id}
                            class="text-green-600 hover:text-green-900"
                          >
                            Activate
                          </button>
                        <% end %>
                      </td>
                    </tr>
                  </tbody>
                </table>
                <%= if @clients == [] do %>
                  <div class="text-center py-8 text-gray-500">
                    No clients registered yet.
                  </div>
                <% end %>
              </div>
            </div>
          </div>
        </div>

        <div class="mt-6 flex items-center justify-between">
          <div class="text-sm text-gray-700">
            Showing <span class="font-medium">{length(@clients)}</span> clients
          </div>
        </div>
      </div>
    </div>
    """
  end

  @impl true
  def handle_event("activate", %{"id" => id}, socket) do
    client = Accounts.get_client!(id)

    case Accounts.update_client_status(client, %{active: true}) do
      {:ok, updated_client} ->
        {:noreply,
         socket
         |> stream_insert(:clients, updated_client)
         |> put_flash(:info, "Client activated successfully.")}

      {:error, _changeset} ->
        {:noreply, put_flash(socket, :error, "Failed to activate client.")}
    end
  end

  @impl true
  def handle_event("deactivate", %{"id" => id}, socket) do
    client = Accounts.get_client!(id)

    case Accounts.update_client_status(client, %{active: false}) do
      {:ok, updated_client} ->
        {:noreply,
         socket
         |> stream_insert(:clients, updated_client)
         |> put_flash(:info, "Client deactivated successfully.")}

      {:error, _changeset} ->
        {:noreply, put_flash(socket, :error, "Failed to deactivate client.")}
    end
  end
end
