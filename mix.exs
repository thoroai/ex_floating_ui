defmodule FloatingUI.MixProject do
  use Mix.Project

  def project do
    [
      app: :ex_floating_ui,
      version: "0.2.1",
      elixir: "~> 1.18",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      dialyzer: [
        list_unused_filters: true,
        flags: [:no_opaque],
        plt_file: {:no_warn, "priv/plts/project.plt"},
        plt_add_apps: [:mix, :credo]
      ],
      aliases: aliases(),
      package: package(),
      deps: deps(),
      docs: docs(),
      name: "ExFloatingUI",
      source_url: "https://github.com/thoroai/ex_floating_ui",
      homepage_url: "https://github.com/thoroai/ex_floating_ui",
      description: """
      Phoenix component library for tooltips, dropdowns, and dynamically positioned menus.
      """
    ]
  end

  # Configuration for the OTP application.
  #
  # Type `mix help compile.app` for more information.
  def application do
    [
      extra_applications: [:logger]
    ]
  end

  def cli do
    [
      preferred_envs: [precommit: :test]
    ]
  end

  # Specifies which paths to compile per environment.
  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  # Specifies your project dependencies.
  #
  # Type `mix help deps` for examples and options.
  defp deps do
    [
      {:phoenix, "~> 1.8.3"},
      {:phoenix_html, "~> 4.1"},
      {:phoenix_live_view, "~> 1.2.16"},
      {:esbuild, "~> 0.10", runtime: Mix.env() == :dev},
      {:tailwind, "~> 0.4", runtime: Mix.env() == :dev},
      {:heroicons,
       github: "tailwindlabs/heroicons",
       tag: "v2.2.0",
       sparse: "optimized",
       app: false,
       compile: false,
       depth: 1,
       only: [:dev, :test]},
      {:typedstruct, "~> 0.6", runtime: false},
      {:lazy_html, ">= 0.1.0", only: :test},
      {:ex_doc, "~> 0.39", only: [:dev, :test], runtime: false},

      # Style & Linting
      {:ex_check, "~> 0.14.0", only: :dev, runtime: false},
      {:credo, ">= 0.0.0", only: [:dev], runtime: false},
      {:styler, "~> 1.10", only: [:dev, :test], runtime: false},
      {:canonical_tailwind, "~> 0.3.5", only: [:dev, :test], runtime: false},
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false},
      {:doctor, ">= 0.0.0", only: [:dev], runtime: false},
      {:gettext, ">= 0.0.0", only: [:dev], runtime: false},
      {:sobelow, ">= 0.0.0", only: [:dev], runtime: false},
      {:mix_audit, ">= 0.0.0", only: [:dev], runtime: false}
    ]
  end

  defp package do
    [
      links: %{
        "GitHub" => "https//github.com/thoroai/ex_floating_ui"
      },
      files: files()
    ]
  end

  defp files do
    ~w"""
    priv
    lib
    mix.exs
    package.json
    priv/static/ex_floating_ui.min.js
    assets/css/ex_floating_ui.css
    """
  end

  defp docs do
    []
  end

  # Aliases are shortcuts or tasks specific to the current project.
  # For example, to install project dependencies and perform other setup tasks, run:
  #
  #     $ mix setup
  #
  # See the documentation for `Mix` for more info on aliases.
  defp aliases do
    [
      setup: ["deps.get", "assets.setup", "assets.build"],
      demo: &demo/1,
      "assets.setup": ["tailwind.install --if-missing", "esbuild.install --if-missing"],
      "assets.build": [
        "compile",
        "tailwind ex_floating_ui",
        "esbuild module",
        "esbuild cdn",
        "esbuild cdn_min",
        "esbuild main"
      ],
      precommit: ["compile --warnings-as-errors", "deps.unlock --unused", "format", "test"]
    ]
  end

  # `mix cmd` starts its program in a new session, so the terminal's Ctrl-C never reaches the demo server. The server is
  # stopped instead when this VM exits and closes the program's stdin.
  defp demo(_args) do
    Mix.Task.run("cmd", [
      "--cd",
      "demo",
      "sh",
      "-c",
      """
      exec 3<&0
      mix deps.get || exit
      mix phx.server 3<&- &
      server=$!
      { cat <&3; kill $server; } >/dev/null 2>&1 &
      wait $server
      """
    ])
  end
end
