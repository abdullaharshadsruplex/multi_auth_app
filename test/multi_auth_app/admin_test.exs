defmodule MultiAuthApp.Accounts.AdminTest do
  use MultiAuthApp.DataCase, async: true

  alias MultiAuthApp.Accounts.Admin

  describe "registration_changeset/3" do
    test "validates and hashes password for valid attributes" do
      changeset =
        Admin.registration_changeset(%Admin{}, %{
          email: "admin@example.com",
          password: "SuperSecure123!"
        })

      assert changeset.valid?
      assert get_change(changeset, :hashed_password)
      refute get_change(changeset, :password)
    end

    test "fails for invalid email format" do
      changeset =
        Admin.registration_changeset(%Admin{}, %{
          email: "invalid-email",
          password: "SuperSecure123!"
        })

      refute changeset.valid?
      assert {"must have the @ sign and no spaces", _} = Keyword.get(changeset.errors, :email)
    end

    test "fails for weak password" do
      changeset =
        Admin.registration_changeset(%Admin{}, %{
          email: "admin@example.com",
          password: "short"
        })

      refute changeset.valid?
    end
  end

  describe "email_changeset/2" do
    test "resets confirmed_at when email is changed" do
      changeset =
        Admin.email_changeset(%Admin{confirmed_at: ~N[2022-01-01 00:00:00]}, %{
          email: "new@example.com"
        })

      assert get_change(changeset, :confirmed_at) == nil
    end
  end

  describe "password_changeset/3" do
    test "validates password confirmation and hashes new password" do
      changeset =
        Admin.password_changeset(%Admin{}, %{
          password: "Secure123!Pass",
          password_confirmation: "Secure123!Pass"
        })

      assert changeset.valid?
      assert get_change(changeset, :hashed_password)
    end

    test "fails if password confirmation does not match" do
      changeset =
        Admin.password_changeset(%Admin{}, %{
          password: "Secure123!Pass",
          password_confirmation: "Mismatch"
        })

      refute changeset.valid?
      assert {"does not match password", _} = changeset.errors[:password_confirmation]
    end
  end

  describe "valid_password?/2" do
    test "returns true for correct password" do
      password = "CorrectPassword123!"
      hashed = Bcrypt.hash_pwd_salt(password)
      admin = %Admin{hashed_password: hashed}

      assert Admin.valid_password?(admin, password)
    end

    test "returns false for incorrect password" do
      hashed = Bcrypt.hash_pwd_salt("CorrectPassword123!")
      admin = %Admin{hashed_password: hashed}

      refute Admin.valid_password?(admin, "WrongPassword")
    end
  end

  describe "confirm_changeset/1" do
    test "sets confirmed_at to current timestamp" do
      changeset = Admin.confirm_changeset(%Admin{})
      assert get_change(changeset, :confirmed_at)
    end
  end

  describe "validate_current_password/2" do
    test "adds error if current password is invalid" do
      hashed = Bcrypt.hash_pwd_salt("RealPassword123!")
      admin = %Admin{hashed_password: hashed}
      changeset = Ecto.Changeset.change(admin)

      invalid = Admin.validate_current_password(changeset, "WrongPassword")
      assert {:current_password, {"is not valid", []}} in invalid.errors
    end

    test "passes if password is correct" do
      password = "RealPassword123!"
      hashed = Bcrypt.hash_pwd_salt(password)
      admin = %Admin{hashed_password: hashed}
      changeset = Ecto.Changeset.change(admin)

      valid = Admin.validate_current_password(changeset, password)
      refute {:current_password} in valid.errors
    end
  end
end
