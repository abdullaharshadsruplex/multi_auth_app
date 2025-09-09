# lib/multi_auth_app/accounts/client_token.ex
defmodule MultiAuthApp.Accounts.ClientToken do
  use Ecto.Schema
  import Ecto.Query

  @hash_algorithm :sha256
  @rand_size 32
  @session_validity_in_days 60
  @confirm_validity_in_days 1
  @reset_password_validity_in_days 1

  schema "client_tokens" do
    field :token, :binary
    field :context, :string
    field :sent_to, :string
    belongs_to :client, MultiAuthApp.Accounts.Client

    timestamps(updated_at: false)
  end

  @doc """
  Generates a token that will be stored in a signed place.
  """
  def build_session_token(client) do
    token = :crypto.strong_rand_bytes(@rand_size)

    {token,
     %MultiAuthApp.Accounts.ClientToken{token: token, context: "session", client_id: client.id}}
  end

  @doc """
  Checks if the token is valid and returns its underlying lookup query.
  """
  def verify_session_token_query(token) do
    query =
      from token in token_and_context_query(token, "session"),
        join: client in assoc(token, :client),
        where:
          token.inserted_at > ago(@session_validity_in_days, "day") and client.active == true,
        select: client

    {:ok, query}
  end

  @doc """
  Builds a token for the given context.
  """
  def build_email_token(client, context) do
    build_hashed_token(client, context, client.email)
  end

  defp build_hashed_token(client, context, sent_to) do
    token = :crypto.strong_rand_bytes(@rand_size)
    hashed_token = :crypto.hash(@hash_algorithm, token)

    {Base.url_encode64(token, padding: false),
     %MultiAuthApp.Accounts.ClientToken{
       token: hashed_token,
       context: context,
       sent_to: sent_to,
       client_id: client.id
     }}
  end

  @doc """
  Checks if the token is valid and returns its underlying lookup query.
  """
  def verify_email_token_query(token, context) do
    case Base.url_decode64(token, padding: false) do
      {:ok, decoded_token} ->
        hashed_token = :crypto.hash(@hash_algorithm, decoded_token)
        days = days_for_context(context)

        query =
          from token in token_and_context_query(hashed_token, context),
            join: client in assoc(token, :client),
            where:
              token.inserted_at > ago(^days, "day") and token.sent_to == client.email and
                client.active == true,
            select: client

        {:ok, query}

      :error ->
        :error
    end
  end

  defp days_for_context("confirm"), do: @confirm_validity_in_days
  defp days_for_context("reset_password"), do: @reset_password_validity_in_days

  @doc """
  Checks if the token is valid and returns its underlying lookup query.
  """
  def verify_change_email_token_query(token, context) do
    case Base.url_decode64(token, padding: false) do
      {:ok, decoded_token} ->
        hashed_token = :crypto.hash(@hash_algorithm, decoded_token)

        query =
          from token in token_and_context_query(hashed_token, context),
            where: token.inserted_at > ago(@confirm_validity_in_days, "day")

        {:ok, query}

      :error ->
        :error
    end
  end

  @doc """
  Returns the given token with the given context.
  """
  def token_and_context_query(token, context) do
    from t in __MODULE__, where: [token: ^token, context: ^context]
  end

  @doc """
  Gets all tokens for the given client for the given contexts.
  """
  def client_and_contexts_query(client, :all) do
    from t in __MODULE__, where: t.client_id == ^client.id
  end

  def client_and_contexts_query(client, [_ | _] = contexts) do
    from t in __MODULE__, where: t.client_id == ^client.id and t.context in ^contexts
  end
end
