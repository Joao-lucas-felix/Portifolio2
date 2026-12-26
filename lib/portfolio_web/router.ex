defmodule PortfolioWeb.Router do
  use PortfolioWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {PortfolioWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :admin do
    plug PortfolioWeb.AdminAuth
  end

  scope "/admin", PortfolioWeb do
    pipe_through :browser

    get "/login", AdminSessionController, :new
    post "/login", AdminSessionController, :create
  end

  scope "/admin", PortfolioWeb do
    pipe_through [:browser, :admin]

    delete "/logout", AdminSessionController, :delete

    live_session :admin, on_mount: {PortfolioWeb.AdminAuth, :require_admin} do
      live "/", AdminLive
    end
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", PortfolioWeb do
    pipe_through :browser

    get "/", PageController, :home
  end

  scope "/", PortfolioWeb do
    pipe_through [:fetch_session, :put_secure_browser_headers]

    get "/attachments/:id", AttachmentController, :show
  end

  # Restringe o LiveDashboard e a prévia de e-mails ao ambiente de desenvolvimento.
  if Application.compile_env(:portfolio, :dev_routes) do
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: PortfolioWeb.Telemetry
      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end
end
