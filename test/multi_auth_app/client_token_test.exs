# test/multi_auth_app/accounts/client_token_test.exs
defmodule MultiAuthApp.Accounts.ClientTokenTest do
  use MultiAuthApp.DataCase

  alias MultiAuthApp.Accounts.ClientToken
  import MultiAuthApp.AccountsFixtures
  import Ecto.Query

  describe "build_session_token/1" do
    test "generates a random token" do
      client = client_fixture()
      {token, client_token} = ClientToken.build_session_token(client)

      assert is_binary(token)
      assert byte_size(token) == 32
      assert client_token.token == token
      assert client_token.context == "session"
      assert client_token.client_id == client.id
    end
  end

  describe "verify_session_token_query/1" do
    test "returns valid query for active client with valid token" do
      client = client_fixture(%{active: true})
      {token, _} = ClientToken.build_session_token(client)

      # Insert the token
      Repo.insert!(%ClientToken{
        token: token,
        context: "session",
        client_id: client.id
      })

      assert {:ok, query} = ClientToken.verify_session_token_query(token)
      assert client == Repo.one(query)
    end

    test "returns no result for expired token" do
      client = client_fixture(%{active: true})
      {token, _} = ClientToken.build_session_token(client)

      # Insert an old token
      {:ok, _} =
        Repo.insert(%ClientToken{
          token: token,
          context: "session",
          client_id: client.id,
          inserted_at: ~N[2020-01-01 00:00:00]
        })

      assert {:ok, query} = ClientToken.verify_session_token_query(token)
      assert is_nil(Repo.one(query))
    end
  end

  describe "build_email_token/2" do
    test "generates a hashed token for email confirmation" do
      client = client_fixture()
      {encoded_token, client_token} = ClientToken.build_email_token(client, "confirm")

      assert is_binary(encoded_token)
      assert client_token.context == "confirm"
      assert client_token.sent_to == client.email
      assert client_token.client_id == client.id

      # Token should be hashed
      assert client_token.token != encoded_token
    end

    test "generates different tokens for different contexts" do
      client = client_fixture()
      {token1, _} = ClientToken.build_email_token(client, "confirm")
      {token2, _} = ClientToken.build_email_token(client, "reset_password")

      assert token1 != token2
    end
  end

  describe "verify_email_token_query/2" do
    test "returns valid query for confirm context" do
      client = client_fixture(%{active: true})
      {encoded_token, token_struct} = ClientToken.build_email_token(client, "confirm")

      # Insert the token
      Repo.insert!(token_struct)

      assert {:ok, query} = ClientToken.verify_email_token_query(encoded_token, "confirm")
      assert client == Repo.one(query)
    end

    test "returns valid query for reset_password context" do
      client = client_fixture(%{active: true})
      {encoded_token, token_struct} = ClientToken.build_email_token(client, "reset_password")

      # Insert the token
      Repo.insert!(token_struct)

      assert {:ok, query} = ClientToken.verify_email_token_query(encoded_token, "reset_password")
      assert client == Repo.one(query)
    end

    test "returns error for invalid token encoding" do
      assert :error = ClientToken.verify_email_token_query("invalid!!!", "confirm")
    end

    test "returns no result for expired confirm token" do
      client = client_fixture(%{active: true})
      {encoded_token, token_struct} = ClientToken.build_email_token(client, "confirm")

      # Insert an old token
      token_struct = %{token_struct | inserted_at: ~N[2020-01-01 00:00:00]}
      Repo.insert!(token_struct)

      assert {:ok, query} = ClientToken.verify_email_token_query(encoded_token, "confirm")
      assert is_nil(Repo.one(query))
    end

    test "returns no result when email doesn't match" do
      client = client_fixture(%{active: true})
      {encoded_token, token_struct} = ClientToken.build_email_token(client, "confirm")

      # Insert token but change the client's email
      Repo.insert!(token_struct)
      Repo.update!(Ecto.Changeset.change(client, email: "changed@example.com"))

      assert {:ok, query} = ClientToken.verify_email_token_query(encoded_token, "confirm")
      assert is_nil(Repo.one(query))
    end
  end

  describe "verify_change_email_token_query/2" do
    test "returns valid query for change email token" do
      client = client_fixture()
      new_email = "new@example.com"

      # Build a token for changing email
      token = :crypto.strong_rand_bytes(32)
      hashed_token = :crypto.hash(:sha256, token)
      encoded_token = Base.url_encode64(token, padding: false)

      Repo.insert!(%ClientToken{
        token: hashed_token,
        context: "change:#{new_email}",
        sent_to: new_email,
        client_id: client.id
      })

      assert {:ok, query} =
               ClientToken.verify_change_email_token_query(encoded_token, "change:#{new_email}")

      assert Repo.one(query)
    end

    test "returns error for invalid token" do
      assert :error =
               ClientToken.verify_change_email_token_query("invalid!!!", "change:new@example.com")
    end

    test "returns no result for expired token" do
      client = client_fixture()
      new_email = "new@example.com"

      token = :crypto.strong_rand_bytes(32)
      hashed_token = :crypto.hash(:sha256, token)
      encoded_token = Base.url_encode64(token, padding: false)

      Repo.insert!(%ClientToken{
        token: hashed_token,
        context: "change:#{new_email}",
        sent_to: new_email,
        client_id: client.id,
        inserted_at: ~N[2020-01-01 00:00:00]
      })

      assert {:ok, query} =
               ClientToken.verify_change_email_token_query(encoded_token, "change:#{new_email}")

      assert is_nil(Repo.one(query))
    end
  end

  describe "token_and_context_query/2" do
    test "returns query for specific token and context" do
      client = client_fixture()
      token = :crypto.strong_rand_bytes(32)

      Repo.insert!(%ClientToken{
        token: token,
        context: "test",
        client_id: client.id
      })

      query = ClientToken.token_and_context_query(token, "test")
      assert Repo.one(query)

      query = ClientToken.token_and_context_query(token, "other")
      assert is_nil(Repo.one(query))
    end
  end

  describe "client_and_contexts_query/2" do
    test "returns all tokens for a client when context is :all" do
      client = client_fixture()

      # Insert multiple tokens with different contexts
      Repo.insert!(%ClientToken{
        token: :crypto.strong_rand_bytes(32),
        context: "session",
        client_id: client.id
      })

      Repo.insert!(%ClientToken{
        token: :crypto.strong_rand_bytes(32),
        context: "confirm",
        client_id: client.id
      })

      Repo.insert!(%ClientToken{
        token: :crypto.strong_rand_bytes(32),
        context: "reset_password",
        client_id: client.id
      })

      query = ClientToken.client_and_contexts_query(client, :all)
      tokens = Repo.all(query)

      assert length(tokens) == 3

      assert Enum.map(tokens, & &1.context) |> Enum.sort() == [
               "confirm",
               "reset_password",
               "session"
             ]
    end

    test "returns tokens for specific contexts" do
      client = client_fixture()

      # Insert multiple tokens
      Repo.insert!(%ClientToken{
        token: :crypto.strong_rand_bytes(32),
        context: "session",
        client_id: client.id
      })

      Repo.insert!(%ClientToken{
        token: :crypto.strong_rand_bytes(32),
        context: "confirm",
        client_id: client.id
      })

      Repo.insert!(%ClientToken{
        token: :crypto.strong_rand_bytes(32),
        context: "reset_password",
        client_id: client.id
      })

      query = ClientToken.client_and_contexts_query(client, ["session", "confirm"])
      tokens = Repo.all(query)

      assert length(tokens) == 2
      assert Enum.map(tokens, & &1.context) |> Enum.sort() == ["confirm", "session"]
    end

    test "returns empty list when no matching tokens" do
      client = client_fixture()
      other_client = client_fixture()

      # Insert token for other client
      Repo.insert!(%ClientToken{
        token: :crypto.strong_rand_bytes(32),
        context: "session",
        client_id: other_client.id
      })

      query = ClientToken.client_and_contexts_query(client, :all)
      assert Repo.all(query) == []
    end
  end
end
