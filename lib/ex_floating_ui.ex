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
      class={[position_class(@config.strategy), "top-0 left-0 z-20", @class]}
      phx-hook="FloatingUI"
      phx-mounted={@mounted}
      data-target={@target}
      {@rest}
    >
      {render_slot(@inner_block)}
      <div
        :if={Keyword.has_key?(@config.middleware.middleware, :arrow)}
        id={"#{@id}-arrow"}
        class="absolute size-3 rotate-45 [border-right-width:inherit] [border-bottom-width:inherit] border-inherit bg-inherit"
      />
    </div>
    """
  end

  @doc """
  A default configuration for floating dropdowns.
  """
  @spec dropdown() :: Configuration.t()
  def dropdown do
    %Configuration{
      placement: :bottom,
      alignment: :end,
      middleware: %Middleware{middleware: [offset: %{main_axis: 10, cross_axis: 15}, flip: true]}
    }
  end

  @doc """
  A default configuration for floating tooltips.
  """
  @spec tooltip() :: Configuration.t()
  def tooltip do
    %Configuration{
      placement: :top,
      middleware: %Middleware{middleware: [offset: 10, shift: true, flip: true, arrow: true]}
    }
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

  defp position_class(:fixed), do: "fixed"
  defp position_class(_), do: "absolute"
end
