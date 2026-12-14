defmodule ExFloatingUI.Configuration do
  @moduledoc """
  A struct configuring the positioning of a FloatingUI element.
  """

  use TypedStruct

  alias ExFloatingUI.Middleware

  @type placement :: :top | :bottom | :left | :right
  @type alignment :: :start | :end | nil

  typedstruct enforce: true do
    field(:placement, placement())
    field(:middleware, Middleware.t())
    field(:alignment, alignment(), enforce: false)
    field(:strategy, :absolute | :fixed, enforce: false)
  end

  defimpl JSON.Encoder, for: __MODULE__ do
    def encode(value, encoder) do
      data = %{
        placement: "#{value.placement}#{if(value.alignment, do: ~s(-#{value.alignment}))}",
        middleware: value.middleware,
        strategy: value.strategy
      }

      JSON.Encoder.encode(data, encoder)
    end
  end
end
