defmodule MultiAuthApp.AccountsTest do
  use MultiAuthApp.DataCase

  alias MultiAuthApp.Accounts

  describe "admins" do
    alias MultiAuthApp.Accounts.Admin

    import MultiAuthApp.AccountsFixtures

    @invalid_attrs %{email: nil, hashed_password: nil, confirmed_at: nil}

    test "get_admin/0 returns all admins" do
      admin = admin_fixture()
      assert Accounts.get_admin!(admin.id) == admin
    end

    test "get_admin!/1 returns the admin with given id" do
      admin = admin_fixture()
      assert Accounts.get_admin!(admin.id) == admin
    end

    test "register_admin/1 with valid data creates a admin" do
      valid_attrs = %{
        email: "some_email@admin.com",
        password: "sOme@1123hashed_password"
      }

      assert {:ok, %Admin{} = admin} = Accounts.register_admin(valid_attrs)
      assert admin.email == "some_email@admin.com"
      assert admin.confirmed_at == nil
    end

    test "register_admin/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Accounts.register_admin(@invalid_attrs)
    end

    test "update_admin_password/3 with valid data updates the admin" do
      admin = admin_fixture()

      update_attrs = %{
        password: "Some123updated@hashed_password"
      }

      assert {:ok, %Admin{} = admin} =
               Accounts.update_admin_password(admin, "Some@hashedpassword787", update_attrs)

      refute admin.updated_at == nil
    end

    test "update_admin_password/3 with invalid data returns error changeset" do
      admin = admin_fixture()

      assert {:error, %Ecto.Changeset{}} =
               Accounts.update_admin_password(admin, admin.password, @invalid_attrs)

      assert admin == Accounts.get_admin!(admin.id)
    end
  end
end
