import Config

esbuild = fn args ->
  [
    args: ~w(./js/ex_floating_ui.js --bundle) ++ args,
    cd: Path.expand("../assets", __DIR__),
    env: %{"NODE_PATH" => Path.expand("../deps", __DIR__)}
  ]
end

config :esbuild,
  version: "0.25.4",
  module: esbuild.(~w(--format=esm --sourcemap --outfile=../priv/static/ex_floating_ui.esm.js)),
  main: esbuild.(~w(--format=cjs --sourcemap --outfile=../priv/static/ex_floating_ui.cjs.js)),
  cdn: esbuild.(~w(--format=iife --target=es2022 --global-name=ExFloatingUI --outfile=../priv/static/ex_floating_ui.js)),
  cdn_min:
    esbuild.(
      ~w(--format=iife --target=es2022 --global-name=ExFloatingUI --minify --outfile=../priv/static/ex_floating_ui.min.js)
    )

config :ex_floating_ui,
  namespace: FloatingUI,
  generators: [timestamp_type: :utc_datetime]

# Configure Elixir's Logger
config :logger, :default_formatter,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

# Use Jason for JSON parsing in Phoenix
config :phoenix, :json_library, Jason

# Configure tailwind (the version is required)
config :tailwind,
  version: "4.1.12",
  ex_floating_ui: [
    args: ~w(
      --input=assets/css/app.css
      --output=priv/static/assets/css/app.css
    ),

    # Import environment specific config. This must remain at the bottom
    # of this file so it overrides the configuration defined above.
    cd: Path.expand("..", __DIR__)
  ]

# import_config "#{config_env()}.exs"
