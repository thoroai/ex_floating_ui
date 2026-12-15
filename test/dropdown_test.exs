defmodule ExFloatingUI.DropdownTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import Phoenix.LiveViewTest

  alias ExFloatingUI.Dropdown

  describe "a disabled dropdown item" do
    test "is marked disabled and can't fire its event" do
      html = html_for(&disabled_item/1)

      assert html =~ ~s(aria-disabled="true")
      assert html =~ "data-disabled"
      refute html =~ "phx-click"
    end

    test "an enabled item keeps its event and hover" do
      html = html_for(&enabled_item/1)

      assert html =~ ~s(phx-click="delete")
      refute html =~ "aria-disabled"
      refute html =~ "data-disabled"
    end
  end

  test "a class is added to the item's defaults" do
    html = html_for(&styled_item/1)

    assert html =~ ~s(class="efu-dropdown-link text-danger")
  end

  defp styled_item(assigns), do: ~H'<Dropdown.dropdown_item class="text-danger">Delete</Dropdown.dropdown_item>'
  defp disabled_item(assigns), do: ~H'<Dropdown.dropdown_item disabled phx-click="delete">Delete</Dropdown.dropdown_item>'
  defp enabled_item(assigns), do: ~H'<Dropdown.dropdown_item phx-click="delete">Delete</Dropdown.dropdown_item>'

  defp html_for(component), do: %{} |> component.() |> rendered_to_string()
end
