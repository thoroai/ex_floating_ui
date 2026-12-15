defmodule ExFloatingUI.TooltipTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import Phoenix.LiveViewTest

  alias ExFloatingUI, as: FloatingUI
  alias ExFloatingUI.Dropdown
  alias ExFloatingUI.Tooltip

  @attribute "data-dismiss-when-unhovered"

  describe "the dismiss-when-unhovered opt-in" do
    # The attribute is what scopes the hook's layout-shift dismissal to hover-driven tooltips, so
    # what it is rendered on — and what it is kept off — is the contract worth pinning down.

    test "a tooltip on its default hover trigger opts in" do
      assert html_for(&default_tooltip/1) =~ @attribute
    end

    test "a tooltip given its own triggers does not" do
      # Shown by a click, so the pointer being elsewhere is not grounds to hide it.
      refute html_for(&clickable_tooltip/1) =~ @attribute
    end

    test "a dropdown never opts in, whatever it is passed" do
      refute html_for(&dropdown/1) =~ @attribute
    end
  end

  defp default_tooltip(assigns) do
    ~H"""
    <Tooltip.tooltip id="hint" target="#trigger">Some help</Tooltip.tooltip>
    """
  end

  defp clickable_tooltip(assigns) do
    ~H"""
    <Tooltip.tooltip
      id="hint"
      target="#trigger"
      triggers={[%FloatingUI.Trigger{trigger: "#trigger", events: [click: :toggle]}]}
    >
      Some help
    </Tooltip.tooltip>
    """
  end

  defp dropdown(assigns) do
    ~H"""
    <Dropdown.dropdown id="menu">
      <:menu_button :let={%{id: id}}>
        <button id={id}>Open</button>
      </:menu_button>
      <li>An item</li>
    </Dropdown.dropdown>
    """
  end

  defp html_for(component), do: rendered_to_string(component.(%{}))
end
