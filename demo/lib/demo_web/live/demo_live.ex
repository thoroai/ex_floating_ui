defmodule DemoWeb.DemoLive do
  @moduledoc false
  use DemoWeb, :live_view

  alias ExFloatingUI.Configuration
  alias ExFloatingUI.Dropdown
  alias ExFloatingUI.Middleware
  alias ExFloatingUI.Tooltip
  alias ExFloatingUI.Trigger

  @panel "hidden rounded-box border border-base-300 bg-base-100 p-3 text-sm shadow-lg"
  @tip "hidden rounded-field bg-neutral px-2 py-1 text-xs text-neutral-content shadow"
  @choices Map.new(~w(top right bottom left start end absolute fixed)a, &{to_string(&1), &1})

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     assign(socket,
       page_title: "ExFloatingUI",
       panel: @panel,
       tip: @tip,
       picked: nil,
       playground: %{
         "placement" => "top",
         "alignment" => "",
         "offset" => "8",
         "flip" => "true",
         "shift" => "true",
         "arrow" => "true",
         "strategy" => "absolute"
       }
     )}
  end

  @impl true
  def handle_event("pick", %{"fruit" => fruit}, socket), do: {:noreply, assign(socket, :picked, fruit)}

  def handle_event("playground", %{"playground" => params}, socket) do
    # Unchecked checkboxes are absent from the params.
    params = Map.merge(%{"flip" => "false", "shift" => "false", "arrow" => "false"}, params)
    {:noreply, assign(socket, :playground, params)}
  end

  @impl true
  def render(assigns) do
    assigns = assign(assigns, :config, playground_config(assigns.playground))

    ~H"""
    <Layouts.app flash={@flash}>
      <section class="mb-14 max-w-3xl">
        <h1 class="text-4xl font-bold tracking-tight">Floating elements for Phoenix LiveView</h1>
        <p class="mt-4 text-lg text-base-content/70">
          Tooltips, dropdowns and popovers positioned by <a
            href="https://floating-ui.com"
            class="link"
          >Floating UI</a>.
          They stay attached to their element while the page scrolls, resizes and patches, configured from Elixir.
        </p>
      </section>

      <.section
        title="Components"
        intro="Tooltip and Dropdown come ready to use. A class passed to a part wins over its default look."
      >
        <.example
          title="Tooltip"
          note="Tooltip.tooltip/1 shows while its target is hovered. These classes swap in daisyUI's neutral colors."
          code={
            ~S'''
            <button id="save">Save</button>
            <Tooltip.tooltip id="save-tip" target="#save" class="bg-neutral text-neutral-content text-xs">
              Saved 2 minutes ago
            </Tooltip.tooltip>
            '''
          }
        >
          <button id="component-save" type="button" class="btn btn-sm">Save</button>
          <Tooltip.tooltip
            id="component-save-tip"
            target="#component-save"
            class="bg-neutral text-xs text-neutral-content"
          >
            Saved 2 minutes ago
          </Tooltip.tooltip>
        </.example>

        <.example
          title="Dropdown"
          note="Dropdown.dropdown/1 opens from its button and closes on blur. Items take a class too."
          code={
            ~S'''
            <Dropdown.dropdown id="actions" class="w-40 text-sm">
              <:menu_button :let={button}>
                <Dropdown.dropdown_button id={button.id} menu={button.menu}>Actions</Dropdown.dropdown_button>
              </:menu_button>
              <Dropdown.dropdown_item class="px-3 py-1.5">Rename</Dropdown.dropdown_item>
              <Dropdown.dropdown_item class="px-3 py-1.5 text-error">Delete</Dropdown.dropdown_item>
              <Dropdown.dropdown_item class="px-3 py-1.5" disabled>Archive</Dropdown.dropdown_item>
            </Dropdown.dropdown>
            '''
          }
        >
          <Dropdown.dropdown id="component-actions" class="w-40 text-sm">
            <:menu_button :let={button}>
              <Dropdown.dropdown_button id={button.id} menu={button.menu} class="btn btn-sm">
                Actions <span class="hero-chevron-down-mini" />
              </Dropdown.dropdown_button>
            </:menu_button>
            <Dropdown.dropdown_item class="px-3 py-1.5">Rename</Dropdown.dropdown_item>
            <Dropdown.dropdown_item class="px-3 py-1.5 text-error">Delete</Dropdown.dropdown_item>
            <Dropdown.dropdown_item class="px-3 py-1.5" disabled>Archive</Dropdown.dropdown_item>
          </Dropdown.dropdown>
        </.example>

        <.example
          title="Restyled in one area"
          note="The colors are CSS variables, so a container can change them for everything inside it."
          code={
            ~S'''
            <div class="[--color-tooltip:var(--color-primary)]">
              <button id="tip-a">Hover</button>
              <Tooltip.tooltip id="tip-a-tip" target="#tip-a">Primary, from the container</Tooltip.tooltip>
            </div>
            '''
          }
        >
          <div class="[--color-tooltip:var(--color-primary)]">
            <button id="component-scoped" type="button" class="btn btn-sm">Hover</button>
            <Tooltip.tooltip id="component-scoped-tip" target="#component-scoped" class="text-xs">
              Primary, from the container
            </Tooltip.tooltip>
          </div>
        </.example>
      </.section>

      <.section title="Presets" intro="Two configurations cover most uses.">
        <.example
          title="Tooltip"
          note="ExFloatingUI.tooltip/0: above the element, with an arrow, kept on screen."
          code={
            ~S'''
            <ExFloatingUI.floating
              id="tooltip"
              config={ExFloatingUI.tooltip()}
              triggers={[ExFloatingUI.Trigger.hover(:target)]}
            >
              Saved 2 minutes ago
            </ExFloatingUI.floating>
            '''
          }
        >
          <button type="button" class="btn btn-sm">
            Hover me
            <ExFloatingUI.floating
              id="preset-tooltip"
              class={@tip}
              config={ExFloatingUI.tooltip()}
              triggers={[Trigger.hover(:target)]}
            >
              Saved 2 minutes ago
            </ExFloatingUI.floating>
          </button>
        </.example>

        <.example
          title="Dropdown"
          note="ExFloatingUI.dropdown/0: below and aligned to the end. A click outside closes it."
          code={
            ~S'''
            <button id="menu-button">Pick a fruit</button>
            <ExFloatingUI.floating
              id="menu"
              target="#menu-button"
              config={ExFloatingUI.dropdown()}
              triggers={[%Trigger{trigger: "#menu-button", events: [click: :toggle, clickaway: :hide]}]}
            >
              <button phx-click={JS.push("pick") |> ExFloatingUI.hide_floating("#menu")}>Apple</button>
            </ExFloatingUI.floating>
            '''
          }
        >
          <div class="flex items-center gap-3">
            <button id="menu-button" type="button" class="btn btn-sm">
              Pick a fruit <span class="hero-chevron-down-mini" />
            </button>
            <span class="text-sm text-base-content/60">{@picked || "Nothing picked"}</span>
          </div>
          <ExFloatingUI.floating
            id="menu"
            class={[@panel, "p-1"]}
            target="#menu-button"
            config={ExFloatingUI.dropdown()}
            triggers={[%Trigger{trigger: "#menu-button", events: [click: :toggle, clickaway: :hide]}]}
          >
            <ul class="menu w-40 p-0">
              <li :for={fruit <- ~w(Apple Banana Cherry)}>
                <button
                  type="button"
                  phx-click={
                    JS.push("pick", value: %{fruit: fruit}) |> ExFloatingUI.hide_floating("#menu")
                  }
                >
                  {fruit}
                </button>
              </li>
            </ul>
          </ExFloatingUI.floating>
        </.example>
      </.section>

      <.section
        title="Triggers"
        intro="A trigger is an element and the events on it that show, hide or toggle the floating element."
      >
        <.example
          title="Hover with a delay"
          note="Shows after 600 ms of hovering, so passing the pointer over it does nothing."
          code={
            ~S'''
            triggers={[ExFloatingUI.Trigger.hover(:target, 600)]}
            '''
          }
        >
          <span class="badge-outline badge cursor-help">
            Slow tooltip
            <ExFloatingUI.floating
              id="slow-tooltip"
              class={@tip}
              config={ExFloatingUI.tooltip()}
              triggers={[Trigger.hover(:target, 600)]}
            >
              Took a moment
            </ExFloatingUI.floating>
          </span>
        </.example>

        <.example
          title="Focus and blur"
          note="Help that appears while the field has focus, from the mouse or the keyboard."
          code={
            ~S'''
            triggers={[%Trigger{trigger: "#email", events: [focus: :show, blur: :hide]}]}
            '''
          }
        >
          <input id="email" type="email" placeholder="you@example.com" class="input input-sm w-64" />
          <ExFloatingUI.floating
            id="email-help"
            class={[@panel, "w-64"]}
            target="#email"
            config={
              %Configuration{
                placement: :right,
                middleware: %Middleware{middleware: [offset: 8, flip: true]}
              }
            }
            triggers={[%Trigger{trigger: "#email", events: [focus: :show, blur: :hide]}]}
          >
            Only used to send receipts. Never shared.
          </ExFloatingUI.floating>
        </.example>

        <.example
          title="A separate trigger"
          note="The panel is attached to the card, but the button opens it. Any selector can be a trigger."
          code={
            ~S'''
            <ExFloatingUI.floating
              id="details"
              target="#order-card"
              triggers={[%Trigger{trigger: "#details-button", events: [click: :toggle, clickaway: :hide]}]}
              ...
            '''
          }
        >
          <div class="flex items-center gap-4">
            <div id="order-card" class="rounded-box border border-base-300 px-4 py-3 text-sm">
              Order #1042
            </div>
            <button id="details-button" type="button" class="btn btn-ghost btn-sm">Details</button>
          </div>
          <ExFloatingUI.floating
            id="details"
            class={@panel}
            target="#order-card"
            config={
              %Configuration{
                placement: :bottom,
                alignment: :start,
                middleware: %Middleware{middleware: [offset: 6]}
              }
            }
            triggers={[
              %Trigger{trigger: "#details-button", events: [click: :toggle, clickaway: :hide]}
            ]}
          >
            3 items, shipped yesterday.
          </ExFloatingUI.floating>
        </.example>

        <.example
          title="From code"
          note="show_floating/2, hide_floating/2 and toggle_floating/2 return LiveView JS commands."
          code={
            ~S'''
            <button phx-click={ExFloatingUI.show_floating("#note")}>Show</button>
            <button phx-click={ExFloatingUI.toggle_floating("#note")}>Toggle</button>
            '''
          }
        >
          <div class="flex items-center gap-2">
            <button type="button" class="btn btn-sm" phx-click={ExFloatingUI.show_floating("#note")}>
              Show
            </button>
            <button type="button" class="btn btn-sm" phx-click={ExFloatingUI.hide_floating("#note")}>
              Hide
            </button>
            <button type="button" class="btn btn-sm" phx-click={ExFloatingUI.toggle_floating("#note")}>
              Toggle
            </button>
            <span id="note-anchor" class="ml-4 size-3 rounded-full bg-primary" />
          </div>
          <ExFloatingUI.floating
            id="note"
            class={@tip}
            target="#note-anchor"
            config={ExFloatingUI.tooltip()}
          >
            Opened from a JS command
          </ExFloatingUI.floating>
        </.example>
      </.section>

      <.section
        title="Strategy"
        intro="Both panels sit inside a box with overflow hidden. An absolute panel is clipped by it; a fixed one is not."
      >
        <.example
          title=":absolute and :fixed"
          note="Open both. :fixed suits panels inside scroll containers, tables and dialogs."
          code={
            ~S'''
            config={%{ExFloatingUI.dropdown() | strategy: :fixed}}
            '''
          }
        >
          <div class="relative flex h-20 items-start gap-3 overflow-hidden rounded-box border border-dashed border-base-300 p-3">
            <button id="absolute-button" type="button" class="btn btn-sm">:absolute</button>
            <button id="fixed-button" type="button" class="btn btn-sm">:fixed</button>
            <ExFloatingUI.floating
              :for={strategy <- [:absolute, :fixed]}
              id={"#{strategy}-panel"}
              class={[@panel, "w-48"]}
              target={"##{strategy}-button"}
              config={%{ExFloatingUI.dropdown() | alignment: :start, strategy: strategy}}
              triggers={[
                %Trigger{trigger: "##{strategy}-button", events: [click: :toggle, clickaway: :hide]}
              ]}
            >
              A panel taller than the box it opens from.
            </ExFloatingUI.floating>
          </div>
        </.example>
      </.section>

      <.section
        title="Positioning"
        intro="Change the configuration, open the panel, then scroll the box so the anchor nears an edge to watch flip and shift work."
        columns="lg:grid-cols-[18rem_1fr]"
      >
        <form
          phx-change="playground"
          class="space-y-3 rounded-box border border-base-300 bg-base-100 p-5"
        >
          <.choice
            name="placement"
            label="placement"
            value={@playground["placement"]}
            options={~w(top right bottom left)}
          />
          <.choice
            name="alignment"
            label="alignment"
            value={@playground["alignment"]}
            options={["", "start", "end"]}
          />
          <.choice
            name="strategy"
            label="strategy"
            value={@playground["strategy"]}
            options={~w(absolute fixed)}
          />
          <label class="block text-sm">
            offset: {@playground["offset"]}px
            <input
              type="range"
              name="playground[offset]"
              min="0"
              max="40"
              value={@playground["offset"]}
              class="range mt-1 range-xs"
            />
          </label>
          <label :for={middleware <- ~w(flip shift arrow)} class="flex items-center gap-2 text-sm">
            <input
              type="checkbox"
              name={"playground[#{middleware}]"}
              value="true"
              checked={@playground[middleware] == "true"}
              class="checkbox checkbox-sm"
            />
            {middleware}
          </label>
          <pre class="overflow-x-auto rounded-field bg-base-200 p-3 text-xs"><code>{inspect(@config, pretty: true, width: 40)}</code></pre>
        </form>

        <div
          id="playground-box"
          phx-hook=".ScrollToCenter"
          class="h-96 overflow-auto rounded-box border border-base-300 bg-base-200"
        >
          <script :type={Phoenix.LiveView.ColocatedHook} name=".ScrollToCenter">
            export default {
              mounted() {
                this.el.scrollTop = (this.el.scrollHeight - this.el.clientHeight) / 2;
                this.el.scrollLeft = (this.el.scrollWidth - this.el.clientWidth) / 2;
              },
            };
          </script>
          <div class="relative flex h-[250%] w-[250%] items-center justify-center">
            <button id="anchor" type="button" class="btn btn-primary">Anchor: click to toggle</button>
            <%!-- A new id per configuration remounts the element, so the hook reads the new configuration. --%>
            <ExFloatingUI.floating
              id={"playground-#{:erlang.phash2(@config)}"}
              class={[@panel, "w-44 bg-base-100"]}
              target="#anchor"
              config={@config}
              triggers={[%Trigger{trigger: "#anchor", events: [click: :toggle]}]}
            >
              {@playground["placement"]}{if @playground["alignment"] != "",
                do: "-#{@playground["alignment"]}"}
            </ExFloatingUI.floating>
          </div>
        </div>
      </.section>
    </Layouts.app>
    """
  end

  defp playground_config(params) do
    middleware =
      [offset: String.to_integer(params["offset"])] ++
        for name <- [:flip, :shift, :arrow], params[to_string(name)] == "true", do: {name, true}

    %Configuration{
      placement: Map.fetch!(@choices, params["placement"]),
      alignment: @choices[params["alignment"]],
      strategy: Map.fetch!(@choices, params["strategy"]),
      middleware: %Middleware{middleware: middleware}
    }
  end

  attr :title, :string, required: true
  attr :intro, :string, required: true
  attr :columns, :string, default: "lg:grid-cols-2"
  slot :inner_block, required: true

  defp section(assigns) do
    ~H"""
    <section class="mb-14">
      <h2 class="text-2xl font-semibold">{@title}</h2>
      <p class="mt-1 text-base-content/70">{@intro}</p>
      <div class={["mt-6 grid grid-cols-1 gap-6", @columns]}>{render_slot(@inner_block)}</div>
    </section>
    """
  end

  attr :title, :string, required: true
  attr :note, :string, required: true
  attr :code, :string, required: true
  slot :inner_block, required: true

  defp example(assigns) do
    ~H"""
    <div class="rounded-box border border-base-300 bg-base-100 p-5">
      <h3 class="font-semibold">{@title}</h3>
      <p class="mt-1 mb-5 text-sm text-base-content/60">{@note}</p>
      {render_slot(@inner_block)}
      <details class="mt-5 text-xs">
        <summary class="cursor-pointer text-base-content/50 select-none">Code</summary>
        <pre class="mt-2 overflow-x-auto rounded-field bg-base-200 p-3"><code>{String.trim(@code)}</code></pre>
      </details>
    </div>
    """
  end

  attr :name, :string, required: true
  attr :label, :string, required: true
  attr :value, :string, required: true
  attr :options, :list, required: true

  defp choice(assigns) do
    ~H"""
    <label class="block text-sm">
      {@label}
      <select name={"playground[#{@name}]"} class="select mt-1 w-full select-sm">
        <option :for={option <- @options} value={option} selected={option == @value}>
          {if option == "", do: "none", else: option}
        </option>
      </select>
    </label>
    """
  end
end
