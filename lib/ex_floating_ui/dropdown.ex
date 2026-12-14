defmodule ExFloatingUI.Dropdown do
  @moduledoc """
  A menu that opens from a button: `dropdown/1`, with `dropdown_button/1` and `dropdown_item/1` for its parts.

  A preconfigured `ExFloatingUI.floating/1`. The menu's default colors come from the `--color-base-100` theme token,
  which `assets/css/ex_floating_ui.css` defines for apps that do not; each part's `class` adds to its defaults, which
  live in that stylesheet's components layer, so a class you pass wins over a default for the same property. Build on `ExFloatingUI.floating/1` directly for a menu of a different shape.
  """
  use Phoenix.Component

  alias ExFloatingUI, as: FloatingUI

  attr(:id, :string, required: true)

  attr(:button_id, :string,
    doc: "Specifies a button id that will be passed to the menu_button slot. Defaults to `<@id>-toggle`"
  )

  attr(:class, :any,
    default: nil,
    doc: "Classes for the menu list, added to its defaults. A class here wins over a default for the same property."
  )

  attr(:config, FloatingUI.Configuration, default: nil)

  attr(:persist, :boolean,
    default: false,
    doc: "Open dropdowns do not close if they are clicked away from when `:persist` is true."
  )

  attr(:triggers, :list,
    default: [],
    examples: [
      [%FloatingUI.Trigger{trigger: :target, events: [click: :toggle]}],
      [%FloatingUI.Trigger{trigger: "#my-button", events: [enter: %{action: :toggle, delay: 200}, focus: :show]}]
    ],
    doc: "A list of additional trigger definitions for UI elements that hide or show this the dropdown.
    By default, a trigger for the dropdown button is included."
  )

  attr(:target, :string, default: nil, doc: "A selector for where the dropdown is placed.")

  slot(:menu_button, required: true)
  slot(:inner_block)

  def dropdown(assigns) do
    assigns = assign(assigns, :button_id, assigns[:button_id] || "#{assigns[:id]}-toggle")

    ~H"""
    {render_slot(@menu_button, %{id: @button_id, menu: @id})}
    <FloatingUI.floating
      id={@id}
      class="hidden w-max focus:outline-hidden"
      config={@config || FloatingUI.dropdown()}
      triggers={[
        %FloatingUI.Trigger{
          trigger: "##{@button_id}",
          events:
            List.flatten([[click: :toggle, focus: :show], (not @persist && [blur: :hide]) || []])
        }
        | @triggers
      ]}
      role="menu"
      aria-orientation="vertical"
      aria-labeledby={@button_id}
      tabindex="-1"
      target={@target || "##{@button_id}"}
    >
      <ul class={["efu-dropdown", @class]}>
        {render_slot(@inner_block)}
      </ul>
    </FloatingUI.floating>
    """
  end

  attr(:id, :string, required: true)
  attr(:menu, :string, required: true, doc: "A CSS selector (typically #id) for the dropdown menu.")
  attr(:assume_menu_is_id, :boolean, default: true, doc: "Will prepend '#' to `:menu` if it does not start with '#'.")
  attr(:class, :any, default: nil, doc: "A string or list of classes for the dropdown button")

  attr(:rest, :global, doc: "Other attributes for the button, such as `phx-click`.")

  slot(:inner_block, required: true)

  def dropdown_button(assigns) do
    menu_id = if assigns[:assume_menu_is_id] and not String.starts_with?(assigns[:menu], "#"), do: "##{assigns[:menu]}"
    assigns = assign(assigns, menu: menu_id || assigns[:menu])

    ~H"""
    <button
      type="button"
      id={@id}
      class={["cursor-pointer", @class]}
      aria-expanded="false"
      aria-haspopup="true"
      {@rest}
    >
      {render_slot(@inner_block)}
    </button>
    """
  end

  attr(:id, :string, default: nil)

  attr(:class, :any,
    default: nil,
    doc: "Classes for the item's tag, added to its defaults. With `tag={nil}`, the slot receives them through `:let`."
  )

  attr(:tag, :any,
    default: "a",
    doc:
      "The name of the HTML tag to render the `:inner_block` slot in. If nil, then `:inner_block` will be rendered as is. Defaults to `<a />`."
  )

  attr(:disabled, :boolean,
    default: false,
    doc:
      "Dims the item, drops its hover, shows the not-allowed cursor, and drops its phx-* events. Needs a string `tag`: with `tag={nil}` the caller renders the inner block, so it stays active."
  )

  attr(:rest, :global, doc: "Applied to tag if tag is specified.")

  slot(:inner_block, required: true)

  def dropdown_item(%{disabled: true} = assigns) do
    assigns = update(assigns, :rest, &Map.reject(&1, fn {key, _value} -> String.starts_with?("#{key}", "phx-") end))

    ~H"""
    <li class="efu-dropdown-item" data-disabled tabindex="-1">
      <.dynamic_tag
        :if={is_binary(@tag)}
        id={@id}
        tag_name={@tag}
        class={["efu-dropdown-link", @class]}
        aria-disabled="true"
        {@rest}
      >
        {render_slot(@inner_block)}
      </.dynamic_tag>
      {if is_nil(@tag), do: render_slot(@inner_block, ["efu-dropdown-link", @class])}
    </li>
    """
  end

  def dropdown_item(assigns) do
    ~H"""
    <li class="efu-dropdown-item" tabindex="-1">
      <.dynamic_tag
        :if={is_binary(@tag)}
        id={@id}
        tag_name={@tag}
        class={["efu-dropdown-link", @class]}
        {@rest}
      >
        {render_slot(@inner_block)}
      </.dynamic_tag>
      {if is_nil(@tag), do: render_slot(@inner_block, ["efu-dropdown-link", @class])}
    </li>
    """
  end
end
