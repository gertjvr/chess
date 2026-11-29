defmodule ChessWeb.Router do
  use ChessWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug ChessWeb.Plugs.BrowserId
    plug :fetch_live_flash
    plug :put_root_layout, html: {ChessWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  scope "/", ChessWeb do
    pipe_through :browser

    live_session :default, on_mount: [ChessWeb.Appearance] do
      live "/", HomeLive
      live "/g/:id", GameLive
    end
  end
end
