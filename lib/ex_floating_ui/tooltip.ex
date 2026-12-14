defmodule ExFloatingUI.Tooltip do
  @moduledoc """
  A floating label shown while its target is hovered: a preconfigured `ExFloatingUI.floating/1`.

  Its default colors come from the `--color-tooltip` theme token, which `assets/css/ex_floating_ui.css` defines for
  apps that do not. `class` adds to the defaults, which live in that stylesheet's components layer, so a class you
  pass wins over a default for the same property.
  """
  use Phoenix.Component

  alias ExFloatingUI, as: FloatingUI

  attr(:id, :string, required: true)

  attr(:class, :any,
    default: nil,
    doc: "Classes added to the tooltip's defaults. A class here wins over a default for the same property."
  )

  attr(:config, FloatingUI.Configuration, default: nil)

  attr(:target, :string,
    default: nil,
    doc: "A query selector for the element this floating element is positioned
    relative to. Using ids are recommend. Defaults to the parent element."
  )

  attr(:triggers, :list,
    default: nil,
    examples: [
      [%FloatingUI.Trigger{trigger: :target, events: [click: :toggle]}],
      [%FloatingUI.Trigger{trigger: "#my-button", events: [enter: %{action: :toggle, delay: 200}, focus: :show]}]
    ],
    doc: "A list of trigger definitions for UI elements that hide or show this floating component."
  )

  attr(:rest, :global)

  slot(:inner_block, required: true)

  @doc """
  A floating label shown while its target is hovered.

  ## Dismissing when the layout moves

  A `mouseleave` only fires when the *pointer* moves. When the layout moves the trigger out from
  under a still pointer instead, none arrives, so `FloatingUI` never learns to hide — and its
  `updated` re-shows the tooltip on the very patch that shifted things.

  `data-dismiss-when-unhovered` opts this element into a second check in the hook: is the pointer
  still over a trigger? Only set when this tooltip is using its own hover triggers. Pass `triggers`
  and it is left off, because a tooltip shown by a click should not vanish because the pointer is
  elsewhere — and `Dropdown`, the other `FloatingUI.floating` caller, never sets it at all.
  """
  def tooltip(assigns) do
    ~H"""
    <FloatingUI.floating
      id={@id}
      class={["efu-tooltip hidden", @class]}
      config={@config || FloatingUI.tooltip()}
      triggers={@triggers || [FloatingUI.Trigger.hover(@target)]}
      target={@target}
      data-dismiss-when-unhovered={is_nil(@triggers) && "true"}
      {@rest}
    >
      {render_slot(@inner_block)}
    </FloatingUI.floating>
    """
  end
end
