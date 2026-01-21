defmodule ExFloatingUI.Middleware do
  @moduledoc """
  A struct configuring individual middleware. Order of middleware matters.
  """
  alias ExFloatingUI.Configuration

  @enforce_keys [:middleware]
  defstruct [:middleware]

  @type offset :: integer() | %{optional(:main_axis) => integer(), optional(:cross_axis) => integer()}
  @type shift :: true | %{optional(:main_axis) => boolean(), optional(:cross_axis) => boolean()}
  @type flip ::
          true
          | %{
              optional(:main_axis) => boolean(),
              optional(:cross_axis) => boolean(),
              optional(:fallback_axis_side_direction) => :none | :start | :end,
              optional(:flip_alignment) => boolean(),
              optional(:fallback_placements) => [Configuration.placement()],
              optional(:fallback_strategy) => :best_fit | :initial_placement
            }
  @type arrow :: true | %{optional(:padding) => integer()}
  @type middleware :: offset() | shift() | flip() | arrow()
  @type t :: %__MODULE__{middleware: [offset: offset(), shift: shift(), flip: flip(), arrow: arrow()]}

  if Code.ensure_loaded?(Jason.Encoder) do
    defimpl Jason.Encoder, for: __MODULE__ do
      def encode(value, opts) do
        as_map =
          Enum.reduce(value.middleware, %{data: %{}, order: []}, fn {middleware, data}, acc ->
            %{acc | data: Map.put_new(acc.data, middleware, camelize_map(data)), order: [middleware | acc.order]}
          end)

        as_map = %{as_map | order: Enum.reverse(as_map.order)}

        Jason.Encode.map(as_map, opts)
      end

      defp camelize_map(map) when is_map(map),
        do: Map.new(map, fn {k, v} -> {Phoenix.Naming.camelize("#{k}", :lower), v} end)

      defp camelize_map(any_val), do: any_val
    end
  end

  if Code.ensure_loaded?(JSON.Encoder) do
    defimpl JSON.Encoder, for: __MODULE__ do
      def encode(value, encoder) do
        as_map =
          Enum.reduce(value.middleware, %{data: %{}, order: []}, fn {middleware, data}, acc ->
            %{acc | data: Map.put_new(acc.data, middleware, camelize_map(data)), order: [middleware | acc.order]}
          end)

        as_map = %{as_map | order: Enum.reverse(as_map.order)}
        JSON.Encoder.encode(as_map, encoder)
      end

      defp camelize_map(map) when is_map(map),
        do: Map.new(map, fn {k, v} -> {Phoenix.Naming.camelize("#{k}", :lower), v} end)

      defp camelize_map(any_val), do: any_val
    end
  end
end
