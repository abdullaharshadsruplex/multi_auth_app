# lib/multi_auth_app/accounts.ex
defmodule MultiAuthApp.Accounts do
  @moduledoc """
  The Accounts context.
  """

  import Ecto.Query, warn: false
  alias MultiAuthApp.Repo

  alias MultiAuthApp.Accounts.{Admin, AdminToken, Client, ClientToken}

  ## Database getters

  @doc """
  Gets an admin by email.
  """
  def get_admin_by_email(email) when is_binary(email) do
    Repo.get_by(Admin, email: email)
  end

  @doc """
  Gets an admin by email and password.
  """
  def get_admin_by_email_and_password(email, password)
      when is_binary(email) and is_binary(password) do
    admin = Repo.get_by(Admin, email: email)
    if Admin.valid_password?(admin, password), do: admin
  end

  @doc """
  Gets a single admin.
  """
  def get_admin!(id), do: Repo.get!(Admin, id)

  ## Admin registration

  @doc """
  Registers an admin.
  """
  def register_admin(attrs) do
    %Admin{}
    |> Admin.registration_changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking admin changes.
  """
  def change_admin_registration(%Admin{} = admin, attrs \\ %{}) do
    Admin.registration_changeset(admin, attrs, hash_password: false)
  end

  ## Settings

  @doc """
  Returns an `%Ecto.Changeset{}` for changing the admin email.
  """
  def change_admin_email(admin, attrs \\ %{}) do
    Admin.email_changeset(admin, attrs)
  end

  @doc """
  Emulates that the email will change without actually changing
  it in the database.
  """
  def apply_admin_email(admin, password, attrs) do
    admin
    |> Admin.email_changeset(attrs)
    |> Admin.validate_current_password(password)
    |> Ecto.Changeset.apply_action(:update)
  end

  @doc """
  Updates the admin email using the given token.
  """
  def update_admin_email(admin, token) do
    context = "change:#{admin.email}"

    with {:ok, query} <- AdminToken.verify_change_email_token_query(token, context),
         %AdminToken{sent_to: email} <- Repo.one(query),
         {:ok, _} <- Repo.transaction(admin_email_multi(admin, email, context)) do
      :ok
    else
      _ -> :error
    end
  end

  defp admin_email_multi(admin, email, context) do
    changeset =
      admin
      |> Admin.email_changeset(%{email: email})
      |> Admin.confirm_changeset()

    Ecto.Multi.new()
    |> Ecto.Multi.update(:admin, changeset)
    |> Ecto.Multi.delete_all(:tokens, AdminToken.admin_and_contexts_query(admin, [context]))
  end

  @doc """
  Delivers the update email instructions to the given admin.
  """
  def deliver_admin_update_email_instructions(
        %Admin{} = admin,
        current_email,
        update_email_url_fun
      )
      when is_function(update_email_url_fun, 1) do
    {encoded_token, admin_token} = AdminToken.build_email_token(admin, "change:#{current_email}")

    Repo.insert!(admin_token)

    MultiAuthApp.AdminNotifier.deliver_update_email_instructions(
      admin,
      update_email_url_fun.(encoded_token)
    )
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for changing the admin password.
  """
  def change_admin_password(admin, attrs \\ %{}) do
    Admin.password_changeset(admin, attrs, hash_password: false)
  end

  @doc """
  Updates the admin password.
  """
  def update_admin_password(admin, password, attrs) do
    changeset =
      admin
      |> Admin.password_changeset(attrs)
      |> Admin.validate_current_password(password)

    Ecto.Multi.new()
    |> Ecto.Multi.update(:admin, changeset)
    |> Ecto.Multi.delete_all(:tokens, AdminToken.admin_and_contexts_query(admin, :all))
    |> Repo.transaction()
    |> case do
      {:ok, %{admin: admin}} -> {:ok, admin}
      {:error, :admin, changeset, _} -> {:error, changeset}
    end
  end

  ## Session

  @doc """
  Generates a session token.
  """
  def generate_admin_session_token(admin) do
    {token, admin_token} = AdminToken.build_session_token(admin)
    Repo.insert!(admin_token)
    token
  end

  @doc """
  Gets the admin with the given signed token.
  """
  def get_admin_by_session_token(token) do
    {:ok, query} = AdminToken.verify_session_token_query(token)
    Repo.one(query)
  end

  @doc """
  Deletes the signed token with the given context.
  """
  def delete_admin_session_token(token) do
    Repo.delete_all(AdminToken.token_and_context_query(token, "session"))
    :ok
  end

  ## Confirmation

  @doc """
  Delivers the confirmation email instructions to the given admin.
  """
  def deliver_admin_confirmation_instructions(%Admin{} = admin, confirmation_url_fun)
      when is_function(confirmation_url_fun, 1) do
    if admin.confirmed_at do
      {:error, :already_confirmed}
    else
      {encoded_token, admin_token} = AdminToken.build_email_token(admin, "confirm")
      Repo.insert!(admin_token)

      MultiAuthApp.AdminNotifier.deliver_confirmation_instructions(
        admin,
        confirmation_url_fun.(encoded_token)
      )
    end
  end

  @doc """
  Confirms an admin by the given token.
  """
  def confirm_admin(token) do
    with {:ok, query} <- AdminToken.verify_email_token_query(token, "confirm"),
         %Admin{} = admin <- Repo.one(query),
         {:ok, %{admin: admin}} <- Repo.transaction(confirm_admin_multi(admin)) do
      {:ok, admin}
    else
      _ -> :error
    end
  end

  defp confirm_admin_multi(admin) do
    Ecto.Multi.new()
    |> Ecto.Multi.update(:admin, Admin.confirm_changeset(admin))
    |> Ecto.Multi.delete_all(:tokens, AdminToken.admin_and_contexts_query(admin, ["confirm"]))
  end

  ## Reset password

  @doc """
  Delivers the reset password email to the given admin.
  """
  def deliver_admin_reset_password_instructions(%Admin{} = admin, reset_password_url_fun)
      when is_function(reset_password_url_fun, 1) do
    {encoded_token, admin_token} = AdminToken.build_email_token(admin, "reset_password")
    Repo.insert!(admin_token)

    MultiAuthApp.AdminNotifier.deliver_reset_password_instructions(
      admin,
      reset_password_url_fun.(encoded_token)
    )
  end

  @doc """
  Gets the admin by reset password token.
  """
  def get_admin_by_reset_password_token(token) do
    with {:ok, query} <- AdminToken.verify_email_token_query(token, "reset_password"),
         %Admin{} = admin <- Repo.one(query) do
      admin
    else
      _ -> nil
    end
  end

  @doc """
  Resets the admin password.
  """
  def reset_admin_password(admin, attrs) do
    Ecto.Multi.new()
    |> Ecto.Multi.update(:admin, Admin.password_changeset(admin, attrs))
    |> Ecto.Multi.delete_all(:tokens, AdminToken.admin_and_contexts_query(admin, :all))
    |> Repo.transaction()
    |> case do
      {:ok, %{admin: admin}} -> {:ok, admin}
      {:error, :admin, changeset, _} -> {:error, changeset}
    end
  end

  # CLIENT FUNCTIONS

  @doc """
  Gets a client by email.
  """
  def get_client_by_email(email) when is_binary(email) do
    Repo.get_by(Client, email: email)
  end

  @doc """
  Gets a client by email and password.
  """
  def get_client_by_email_and_password(email, password)
      when is_binary(email) and is_binary(password) do
    client = Repo.get_by(Client, email: email, active: true)
    if Client.valid_password?(client, password), do: client
  end

  @doc """
  Gets a single client.
  """
  def get_client!(id), do: Repo.get!(Client, id)

  @doc """
  Lists all clients.
  """
  def list_clients do
    Repo.all(Client)
  end

  @doc """
  Updates client active status.
  """
  def update_client_status(client, attrs) do
    client
    |> Client.active_changeset(attrs)
    |> Repo.update()
  end

  ## Client registration

  @doc """
  Registers a client.
  """
  def register_client(attrs) do
    %Client{}
    |> Client.registration_changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking client changes.
  """
  def change_client_registration(%Client{} = client, attrs \\ %{}) do
    Client.registration_changeset(client, attrs, hash_password: false)
  end

  ## Settings

  @doc """
  Returns an `%Ecto.Changeset{}` for changing the client email.
  """
  def change_client_email(client, attrs \\ %{}) do
    Client.email_changeset(client, attrs, validate_email: false)
  end

  @doc """
  Emulates that the email will change without actually changing
  it in the database.

  ## Examples

      iex> apply_client_email(client, "valid password", %{email: ...})
      {:ok, %Client{}}

      iex> apply_client_email(client, "invalid password", %{email: ...})
      {:error, %Ecto.Changeset{}}

  """
  def apply_client_email(client, password, attrs) do
    client
    |> Client.email_changeset(attrs)
    |> Client.validate_current_password(password)
    |> Ecto.Changeset.apply_action(:update)
  end

  @doc """
  Updates the client email using the given token.
  """
  def update_client_email(client, token) do
    context = "change:#{client.email}"

    with {:ok, query} <- ClientToken.verify_change_email_token_query(token, context),
         %ClientToken{sent_to: email} <- Repo.one(query),
         {:ok, _} <- Repo.transaction(client_email_multi(client, email, context)) do
      :ok
    else
      _ -> :error
    end
  end

  defp client_email_multi(client, email, context) do
    changeset =
      client
      |> Client.email_changeset(%{email: email})
      |> Client.confirm_changeset()

    Ecto.Multi.new()
    |> Ecto.Multi.update(:client, changeset)
    |> Ecto.Multi.delete_all(:tokens, ClientToken.client_and_contexts_query(client, [context]))
  end

  @doc """
  Delivers the update email instructions to the given client.
  """
  def deliver_client_update_email_instructions(
        %Client{} = client,
        current_email,
        update_email_url_fun
      )
      when is_function(update_email_url_fun, 1) do
    {encoded_token, client_token} =
      ClientToken.build_email_token(client, "change:#{current_email}")

    Repo.insert!(client_token)

    MultiAuthApp.Accounts.ClientNotifier.deliver_update_email_instructions(
      client,
      update_email_url_fun.(encoded_token)
    )
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for changing the client password.
  """
  def change_client_password(client, attrs \\ %{}) do
    Client.password_changeset(client, attrs, hash_password: false)
  end

  @doc """
  Updates the client password.
  """
  def update_client_password(client, password, attrs) do
    changeset =
      client
      |> Client.password_changeset(attrs)
      |> Client.validate_current_password(password)

    Ecto.Multi.new()
    |> Ecto.Multi.update(:client, changeset)
    |> Ecto.Multi.delete_all(:tokens, ClientToken.client_and_contexts_query(client, :all))
    |> Repo.transaction()
    |> case do
      {:ok, %{client: client}} -> {:ok, client}
      {:error, :client, changeset, _} -> {:error, changeset}
    end
  end

  ## Session

  @doc """
  Generates a session token.
  """
  def generate_client_session_token(client) do
    {token, client_token} = ClientToken.build_session_token(client)
    Repo.insert!(client_token)
    token
  end

  @doc """
  Gets the client with the given signed token.
  """
  def get_client_by_session_token(token) do
    {:ok, query} = ClientToken.verify_session_token_query(token)
    Repo.one(query)
  end

  @doc """
  Deletes the signed token with the given context.
  """
  def delete_client_session_token(token) do
    Repo.delete_all(ClientToken.token_and_context_query(token, "session"))
    :ok
  end

  ## Confirmation

  @doc """
  Delivers the confirmation email instructions to the given client.
  """
  def deliver_client_confirmation_instructions(%Client{} = client, confirmation_url_fun)
      when is_function(confirmation_url_fun, 1) do
    if client.confirmed_at do
      {:error, :already_confirmed}
    else
      {encoded_token, client_token} = ClientToken.build_email_token(client, "confirm")
      Repo.insert!(client_token)

      MultiAuthApp.Accounts.ClientNotifier.deliver_confirmation_instructions(
        client,
        confirmation_url_fun.(encoded_token)
      )
    end
  end

  @doc """
  Confirms a client by the given token.
  """
  def confirm_client(token) do
    with {:ok, query} <- ClientToken.verify_email_token_query(token, "confirm"),
         %Client{} = client <- Repo.one(query),
         {:ok, %{client: client}} <- Repo.transaction(confirm_client_multi(client)) do
      {:ok, client}
    else
      _ -> :error
    end
  end

  defp confirm_client_multi(client) do
    Ecto.Multi.new()
    |> Ecto.Multi.update(:client, Client.confirm_changeset(client))
    |> Ecto.Multi.delete_all(:tokens, ClientToken.client_and_contexts_query(client, ["confirm"]))
  end

  ## Reset password

  @doc """
  Delivers the reset password email to the given client.
  """
  def deliver_client_reset_password_instructions(%Client{} = client, reset_password_url_fun)
      when is_function(reset_password_url_fun, 1) do
    {encoded_token, client_token} = ClientToken.build_email_token(client, "reset_password")
    Repo.insert!(client_token)

    MultiAuthApp.Accounts.ClientNotifier.deliver_reset_password_instructions(
      client,
      reset_password_url_fun.(encoded_token)
    )
  end

  @doc """
  Gets the client by reset password token.
  """
  def get_client_by_reset_password_token(token) do
    with {:ok, query} <- ClientToken.verify_email_token_query(token, "reset_password"),
         %Client{} = client <- Repo.one(query) do
      client
    else
      _ -> nil
    end
  end

  @doc """
  Resets the client password.
  """
  def reset_client_password(client, attrs) do
    Ecto.Multi.new()
    |> Ecto.Multi.update(:client, Client.password_changeset(client, attrs))
    |> Ecto.Multi.delete_all(:tokens, ClientToken.client_and_contexts_query(client, :all))
    |> Repo.transaction()
    |> case do
      {:ok, %{client: client}} -> {:ok, client}
      {:error, :client, changeset, _} -> {:error, changeset}
    end
  end
end
