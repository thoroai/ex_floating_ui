# FloatingUI

> [!IMPORTANT]
> This library is not affiliated with the [FloatingUI](https://floating-ui.com) project.
> FloatingUI supports frameworks like Vue and React, but not Phoenix, so this library is
> to bring FloatingUI in to the wonderful world of Elixir and Phoenix.

## Features

- `ExFloatingUI.floating/1`: any element positioned against another, with placement, flip, shift, offset and an
  arrow, shown and hidden by hover, focus, click or `JS` commands.
- `ExFloatingUI.Dropdown` and `ExFloatingUI.Tooltip`: a menu and a tooltip built on it, with default colors an app can
  restyle.

## Installation

Add `ex_floating_ui` to your list of dependencies in `mix.exs` of your Phoenix application.
```elixir
def deps do
  [{:ex_floating_ui, "~> 0.2.0"}]
end
```

The configuration structs encode with Elixir's built-in `JSON`, so Phoenix must use it.

```elixir
config :phoenix, :json_library, JSON
```

`ex_floating_ui` integrates the [Floating UI](https://floating-ui.com/) library using Phoenix hooks,
so the hook must be added to your `app.js`.

```js
import { Socket } from "phoenix";
import { LiveSocket } from "phoenix_live_view";
import ex_floating_ui from "ex_floating_ui";

let liveSocket = new LiveSocket("/live", Socket, { hooks: { ...ex_floating_ui } });
```

Add the components to your Tailwind `app.css`, along with the default colors for `Dropdown` and `Tooltip`.

```css
@import "tailwindcss";
@import "../../deps/ex_floating_ui/assets/css/ex_floating_ui.css";
@source "../../deps/ex_floating_ui/lib";
```

## Styling

`Dropdown` and `Tooltip` take their colors from two theme tokens, `--color-base-100` for the menu and
`--color-tooltip` for the tooltip. `ex_floating_ui.css` gives each a light and dark default; define the token in your
own theme, or on any container to change it in just that area. The rest of their default look lives in the
stylesheet's components layer, on the `efu-*` classes. Every part takes one `class`, added to its defaults, and
utilities rank above the components layer, so a class you pass wins over a default for the same property.

```heex
<Tooltip.tooltip id="save-tip" target="#save" class="bg-black px-2 py-1 text-xs">
  Saves the draft
</Tooltip.tooltip>
```
