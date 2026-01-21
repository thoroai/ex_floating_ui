defmodule ExFloatingUI do
  @moduledoc """
  Provides a sensible, data-driven interface for creating FloatingUI elements and menus.

  `floating/1` is a container component that hooks into FloatingUI via a LiveView JS hook.
  `ExFloatingUI.Configuration` configures how `floating/1` will be positioned
  relative to some other html element. Not all of FloatingUI's features are configurable, or
  supported by `ExFloatingUI.Configuration`.

  FloatingUI: https://floating-ui.com/docs/getting-started
  """
  use Phoenix.Component

  alias ExFloatingUI.Configuration
  alias ExFloatingUI.Middleware
  alias ExFloatingUI.Trigger
  alias Phoenix.LiveView.JS

  attr(:id, :string, required: true)
  attr(:class, :any, default: nil, doc: "A string or list of classes.")
  attr(:config, Configuration, required: true)

  attr(:target, :string,
    default: nil,
    examples: ["#my-component"],
    doc: "A query selector for the element this floating element is positioned
    relative to. Using ids are recommend. Defaults to the parent element."
  )

  attr(:triggers, :list,
    default: nil,
    examples: [
      [%Trigger{trigger: :target, events: [click: :toggle]}],
      [%Trigger{trigger: "#my-button", events: [hover: %{action: :toggle, delay: 200}, focus: :show]}]
    ],
    doc: "A list of trigger definitions for UI elements that hide or show the floating component."
  )

  attr(:rest, :global)

  slot(:inner_block, required: true)

  def floating(assigns) do
    assigns = assign(assigns, :mounted, JS.dispatch("configure", to: "##{assigns.id}", detail: assigns.config))

    assigns =
      case assigns.triggers do
        nil ->
          assigns

        [_ | _] ->
          assign(
            assigns,
            :mounted,
            JS.dispatch(assigns.mounted, "attachTriggers",
              to: "##{assigns.id}",
              detail: %{triggers: assigns.triggers}
            )
          )
      end

    ~H"""
    <div
      id={@id}
      class={["absolute top-0 left-0 z-20", @class]}
      phx-hook="FloatingUI"
      phx-mounted={@mounted}
      data-target={@target}
      {@rest}
    >
      {render_slot(@inner_block)}
      <div
        :if={Keyword.has_key?(@config.middleware.middleware, :arrow)}
        id={"#{@id}-arrow"}
        class="absolute bg-inherit size-3 rotate-45"
      />
    </div>
    """
  end

  attr(:id, :string, required: true)

  attr(:button_id, :string,
    doc: "Specifies a button id that will be passed to the menu_button slot. Defaults to `<@id>-toggle`"
  )

  attr(:root_class, :any, default: nil, doc: "A string or list of classes to style the root element of the dropdown.")
  attr(:wrapper_class, :any, default: nil, doc: "A string or list of classes to style the outer menu container.")
  attr(:class, :any, default: nil, doc: "A string or list of classes to style the inner menu container.")
  attr(:config, Configuration, default: nil)

  attr(:persist, :boolean,
    default: false,
    doc: "Open dropdowns do not close if they are clicked away from when `:persist` is true."
  )

  attr(:triggers, :list,
    default: [],
    examples: [
      [%Trigger{trigger: :target, events: [click: :toggle]}],
      [%Trigger{trigger: "#my-button", events: [enter: %{action: :toggle, delay: 200}, focus: :show]}]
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
    <div class={@root_class}>
      {render_slot(@menu_button, %{id: @button_id, menu: @id})}
      <.floating
        id={@id}
        class={[
          "hidden w-max rounded-md shadow-lg ring-1 ring-gray-900/5 focus:outline-hidden",
          @wrapper_class || "py-2 bg-white dark:bg-gray-900"
        ]}
        config={@config || Configuration.dropdown()}
        triggers={[
          %Trigger{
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
        <ul class={@class}>
          {render_slot(@inner_block)}
        </ul>
      </.floating>
    </div>
    """
  end

  attr(:id, :string, required: true)
  attr(:menu, :string, required: true, doc: "A CSS selector (typically #id) for the dropdown menu.")
  attr(:assume_menu_is_id, :boolean, default: true, doc: "Will prepend '#' to `:menu` if it does not start with '#'.")
  attr(:class, :any, default: nil, doc: "A string or list of classes for the dropdown button")

  attr(:rest, :global,
    doc:
      "If provided the `phx-click` attribute, the value should be of struct `%JS{}`, and will be added to the `Phoenix.Components.Dropdown.Ops.toggle_dropdown` operation."
  )

  slot(:inner_block, required: true)

  def dropdown_button(assigns) do
    menu_id = if assigns[:assume_menu_is_id] and not String.starts_with?(assigns[:menu], "#"), do: "##{assigns[:menu]}"
    assigns = assign(assigns, menu: menu_id || assigns[:menu])

    ~H"""
    <button
      type="button"
      id={@id}
      class={["hover:cursor-pointer", @class]}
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
    doc:
      "A string or list of classes. Overrides default classes. Only applied to tag if tag is specified, or use `:let` to get default classes if `:tag` is nil."
  )

  attr(:class_extra, :any,
    default: nil,
    doc: "A string or list of classes. Does not override default classes. Only applied to tag if tag is specified."
  )

  attr(:wrapper_class, :any,
    default: nil,
    doc: "A string or list of classes to apply to the list item. Overrides default classes."
  )

  attr(:hover_class, :any, default: nil, doc: "A string or list of classes to apply to the list item on hover.")

  attr(:wrapper_class_extra, :any,
    default: nil,
    doc: "A string or list of classes to apply to the list item. Does not override default classes."
  )

  attr(:tag, :any,
    default: "a",
    doc:
      "The name of the HTML tag to render the `:inner_block` slot in. If nil, then `:inner_block` will be rendered as is. Defaults to `<a />`."
  )

  attr(:rest, :global, doc: "Applied to tag if tag is specified.")

  slot(:inner_block, required: true)

  def dropdown_item(assigns) do
    ~H"""
    <li
      class={[
        "cursor-pointer select-none",
        @hover_class || "hover:opacity-50",
        @wrapper_class || "",
        @wrapper_class_extra
      ]}
      tabindex="-1"
    >
      <.dynamic_tag
        :if={is_binary(@tag)}
        id={@id}
        tag_name={@tag}
        class={[
          @class || "w-full h-full flex gap-2 items-center align-middle rounded-md",
          @class_extra
        ]}
        {@rest}
      >
        {render_slot(@inner_block)}
      </.dynamic_tag>
      {if is_nil(@tag), do: render_slot(@inner_block, @class)}
    </li>
    """
  end

  attr(:id, :string, required: true)
  attr(:class, :any, default: nil)
  attr(:class_extra, :any, default: nil)
  attr(:config, Configuration, default: nil)

  attr(:target, :string,
    default: nil,
    doc: "A query selector for the element this floating element is positioned
    relative to. Using ids are recommend. Defaults to the parent element."
  )

  attr(:triggers, :list,
    default: nil,
    examples: [
      [%Trigger{trigger: :target, events: [click: :toggle]}],
      [%Trigger{trigger: "#my-button", events: [enter: %{action: :toggle, delay: 200}, focus: :show]}]
    ],
    doc: "A list of trigger definitions for UI elements that hide or show this floating component."
  )

  attr(:rest, :global)

  slot(:inner_block, required: true)

  def tooltip(assigns) do
    ~H"""
    <.floating
      id={@id}
      class={[
        "hidden",
        @class || "p-2 rounded-md bg-slate-900 dark:bg-slate-950 text-white",
        @class_extra
      ]}
      config={@config || Configuration.tooltip()}
      triggers={@triggers || [Trigger.hover(@target)]}
      target={@target}
      {@rest}
    >
      {render_slot(@inner_block)}
    </.floating>
    """
  end

  @spec update_middleware(Configuration.t(), atom(), Middleware.middleware()) :: Configuration.t()
  def update_middleware(configuration, middleware, value) do
    %{
      configuration
      | middleware: %Middleware{
          middleware: Keyword.update!(configuration.middleware.middleware, middleware, fn _ -> value end)
        }
    }
  end

  @doc """
  Programmatically toggle a FloatingUI component.

  It is recommended to use `ExFloatingUI.Trigger` over
  Phoenix JS. Use only to forcefully toggle a FloatingUI component.
  """
  @spec toggle_floating(JS.t(), String.t()) :: JS.t()
  def toggle_floating(%JS{} = js \\ %JS{}, to), do: JS.dispatch(js, "toggle", to: to)

  @doc """
  Programmatically hide a FloatingUI component.

  It is recommended to use `ExFloatingUI.Trigger` over
  Phoenix JS. Use only to forcefully hide a FloatingUI component.
  """
  @spec hide_floating(JS.t(), String.t()) :: JS.t()
  def hide_floating(%JS{} = js \\ %JS{}, to), do: JS.dispatch(js, "hide", to: to)

  @doc """
  Programmatically show a FloatingUI component.

  It is recommended to use `ExFloatingUI.Trigger` over
  Phoenix JS. Use only to forcefully show a FloatingUI component.
  """
  @spec show_floating(JS.t(), String.t()) :: JS.t()
  def show_floating(%JS{} = js \\ %JS{}, to), do: JS.dispatch(js, "show", to: to)
end
