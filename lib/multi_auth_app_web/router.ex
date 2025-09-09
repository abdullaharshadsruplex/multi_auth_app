# lib/multi_auth_app_web/router.ex
defmodule MultiAuthAppWeb.Router do
  use MultiAuthAppWeb, :router
  import MultiAuthAppWeb.AdminAuth
  import MultiAuthAppWeb.ClientAuth

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, {MultiAuthAppWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    plug :fetch_current_admin
    plug :fetch_current_client
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  # Public routes
  scope "/", MultiAuthAppWeb do
    pipe_through :browser

    get "/", PageController, :home
  end

  # Client authentication routes
  scope "/clients", MultiAuthAppWeb do
    pipe_through [:browser, :redirect_if_client_is_authenticated]

    live_session :redirect_if_client_is_authenticated,
      on_mount: [{MultiAuthAppWeb.ClientAuth, :redirect_if_client_is_authenticated}] do
      live "/register", ClientRegistrationLive, :new
      live "/log_in", ClientLoginLive, :new
      live "/reset_password", ClientForgotPasswordLive, :new
      live "/reset_password/:token", ClientResetPasswordLive, :edit
    end

    post "/log_in", ClientSessionController, :create
  end

  # Client authenticated routes
  scope "/clients", MultiAuthAppWeb do
    pipe_through [:browser, :require_authenticated_client]

    live_session :require_authenticated_client,
      on_mount: [{MultiAuthAppWeb.ClientAuth, :ensure_authenticated}] do
      live "/dashboard", ClientDashboardLive, :index
      live "/settings", ClientSettingsLive, :edit
      live "/settings/confirm_email/:token", ClientSettingsLive, :confirm_email
    end
  end

  # Admin authentication routes
  scope "/admin", MultiAuthAppWeb do
    pipe_through [:browser, :redirect_if_admin_is_authenticated]

    live_session :redirect_if_admin_is_authenticated,
      on_mount: [{MultiAuthAppWeb.AdminAuth, :redirect_if_admin_is_authenticated}] do
      live "/log_in", AdminLoginLive, :new
      #live "/reset_password", AdminForgotPasswordLive, :new
      #live "/reset_password/:token", AdminResetPasswordLive, :edit
    end

    post "/log_in", AdminSessionController, :create
  end

  # Admin authenticated routes
  scope "/admin", MultiAuthAppWeb do
    pipe_through [:browser, :require_authenticated_admin]

    live_session :require_authenticated_admin,
      on_mount: [{MultiAuthAppWeb.AdminAuth, :ensure_authenticated}] do
      live "/", AdminDashboardLive, :index
      live "/clients", AdminClientsLive, :index
      live "/settings", AdminSettingsLive, :edit
      live "/settings/confirm_email/:token", AdminSettingsLive, :confirm_email
    end
  end

  # Logout routes
  scope "/clients", MultiAuthAppWeb do
    pipe_through [:browser]

    delete "/log_out", ClientSessionController, :delete

    live_session :current_client,
      on_mount: [{MultiAuthAppWeb.ClientAuth, :mount_current_client}] do
      live "/confirm/:token", ClientConfirmationLive, :edit
      live "/confirm", ClientConfirmationInstructionsLive, :new
    end
  end

  scope "/admin", MultiAuthAppWeb do
    pipe_through [:browser]

    delete "/log_out", AdminSessionController, :delete

    live_session :current_admin,
      on_mount: [{MultiAuthAppWeb.AdminAuth, :mount_current_admin}] do
      #live "/confirm/:token", AdminConfirmationLive, :edit
      #live "/confirm", AdminConfirmationInstructionsLive, :new
    end
  end

  # Enable LiveDashboard and Swoosh mailbox preview in development
  if Application.compile_env(:multi_auth_app, :dev_routes) do
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: MultiAuthAppWeb.Telemetry
      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end
end
