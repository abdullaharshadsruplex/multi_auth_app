defmodule MultiAuthAppWeb.PageController do
  use MultiAuthAppWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
