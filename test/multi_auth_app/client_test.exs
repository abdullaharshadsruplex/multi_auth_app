defmodule MultiAuthApp.Accounts.ClientTest do
  use MultiAuthApp.DataCase, async: true

  alias MultiAuthApp.Accounts.Client

  describe "registration_changeset/3" do
    test "validates and hashes password" do
      changeset =
        Client.registration_changeset(%Client{}, %{
          email: "user@example.com",
          password: "SuperSecure123!"
        })

      assert changeset.valid?
      assert get_change(changeset, :hashed_password)
    end

    test "invalid email format" do
      changeset =
        Client.registration_changeset(%Client{}, %{
          email: "invalid",
          password: "SecurePassword123!"
        })

      refute changeset.valid?
      assert changeset.errors[:email]
    end
  end

  describe "email_changeset/2" do
    test "requires change in email" do
      changeset =
        Client.email_changeset(%Client{email: "user@example.com"}, %{
          email: "user@example.com"
        })

      refute changeset.valid?
      assert {"did not change", _} = changeset.errors[:email]
    end
  end

  describe "password_changeset/3" do
    test "validates confirmation" do
      changeset =
        Client.password_changeset(%Client{}, %{
          password: "SecurePass123!",
          password_confirmation: "SecurePass123!"
        })

      assert changeset.valid?
    end

    test "fails when confirmation does not match" do
      changeset =
        Client.password_changeset(%Client{}, %{
          password: "SecurePass123!",
          password_confirmation: "Wrong"
        })

      refute changeset.valid?
      assert changeset.errors[:password_confirmation]
    end
  end

  describe "active_changeset/1" do
    test "validates presence of active field" do
      changeset = Client.active_changeset(%Client{}, %{active: false})
      assert changeset.valid?
    end
  end

  describe "confirm_changeset/1" do
    test "sets confirmed_at to current time" do
      changeset = Client.confirm_changeset(%Client{})
      assert get_change(changeset, :confirmed_at)
    end
  end

  describe "valid_password?/2" do
    test "returns true if password is correct" do
      password = "ValidPass123!"
      hashed = Bcrypt.hash_pwd_salt(password)
      client = %Client{hashed_password: hashed}

      assert Client.valid_password?(client, password)
    end

    test "returns false if password is incorrect" do
      hashed = Bcrypt.hash_pwd_salt("CorrectPass123!")
      client = %Client{hashed_password: hashed}

      refute Client.valid_password?(client, "WrongPass")
    end
  end

  describe "validate_current_password/2" do
    test "returns changeset with error when password is invalid" do
      hashed = Bcrypt.hash_pwd_salt("CorrectPass123!")
      client = %Client{hashed_password: hashed}
      changeset = Ecto.Changeset.change(client)

      result = Client.validate_current_password(changeset, "WrongPassword")
      assert {:current_password, {"is not valid", []}} in result.errors
    end
  end
end
