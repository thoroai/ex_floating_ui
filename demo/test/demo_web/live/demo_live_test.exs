defmodule DemoWeb.DemoLiveTest do
  use DemoWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  test "the playground rebuilds the configuration from the form", %{conn: conn} do
    {:ok, view, html} = live(conn, ~p"/")
    assert html =~ "Floating elements for Phoenix LiveView"

    html =
      view
      |> element("form[phx-change=playground]")
      |> render_change(%{playground: %{placement: "left", alignment: "end", offset: "12", strategy: "fixed"}})

    assert html =~ "left-end"
    assert html =~ "strategy: :fixed"
  end
end
