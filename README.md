# FloatingUI

> [!IMPORTANT]
> This library is not affiliated with the [FloatingUI](https://floating-ui.com) project.
> FloatingUI supports frameworks like Vue and React, but not Phoenix, so this library is
> to bring FloatingUI in to the wonderful world of Elixir and Phoenix.

## Features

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

You must add the components to your Tailwind `app.css`.

```css
@import "tailwindcss";
@source "../deps/ex_floating_ui/lib/ex_floating_ui.ex";
```
