defmodule FloatingUIWebWeb.PageController do
  use FloatingUIWebWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
