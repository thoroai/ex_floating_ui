defmodule FloatingUIWeb.PageController do
  use FloatingUIWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
