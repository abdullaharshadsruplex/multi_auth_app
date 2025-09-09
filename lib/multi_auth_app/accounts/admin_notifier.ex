# lib/multi_auth_app/admin_notifier.ex
defmodule MultiAuthApp.AdminNotifier do
  import Swoosh.Email

  alias MultiAuthApp.Mailer

  # Delivers the email using the application mailer.
  defp deliver(recipient, subject, body) do
    email =
      new()
      |> to(recipient)
      # Change this to your actual email
      |> from({"MultiAuthApp Admin", "admin@example.com"})
      |> subject(subject)
      |> text_body(body)

    with {:ok, _metadata} <- Mailer.deliver(email) do
      {:ok, email}
    end
  end

  @doc """
  Deliver instructions to confirm admin account.
  """
  def deliver_confirmation_instructions(admin, url) do
    deliver(admin.email, "Admin Confirmation Instructions", """

    ==============================

    Hi #{admin.email},

    You can confirm your admin account by visiting the URL below:

    #{url}

    If you didn't create an admin account with us, please ignore this.

    ==============================
    """)
  end

  @doc """
  Deliver instructions to reset an admin password.
  """
  def deliver_reset_password_instructions(admin, url) do
    deliver(admin.email, "Admin Password Reset Instructions", """

    ==============================

    Hi #{admin.email},

    You can reset your admin password by visiting the URL below:

    #{url}

    If you didn't request this change, please ignore this.

    ==============================
    """)
  end

  @doc """
  Deliver instructions to update an admin email.
  """
  def deliver_update_email_instructions(admin, url) do
    deliver(admin.email, "Admin Email Update Instructions", """

    ==============================

    Hi #{admin.email},

    You can change your admin email by visiting the URL below:

    #{url}

    If you didn't request this change, please ignore this.

    ==============================
    """)
  end
end
