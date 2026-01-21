defmodule ExFloatingUI.Configuration do
  @moduledoc """
  A struct configuring the positioning of a FloatingUI element.
  """

  alias ExFloatingUI.Middleware

  @enforce_keys [:placement, :middleware]
  defstruct [:placement, :middleware, alignment: nil]

  @type placement :: :top | :bottom | :left | :right
  @type alignment :: :start | :end | nil

  @type t :: %__MODULE__{placement: placement(), alignment: alignment(), middleware: Middleware.t()}

  @doc """
  A default configuration for floating dropdowns.
  """
  @spec dropdown() :: t()
  def dropdown do
    %__MODULE__{
      placement: :bottom,
      alignment: :end,
      middleware: %Middleware{middleware: [offset: %{main_axis: 10, cross_axis: 15}, flip: true]}
    }
  end

  @doc """
  A default configuration for floating tooltips.
  """
  @spec tooltip() :: t()
  def tooltip do
    %__MODULE__{
      placement: :top,
      middleware: %Middleware{middleware: [offset: 10, shift: true, flip: true, arrow: true]}
    }
  end

  if Code.ensure_loaded?(Jason.Encoder) do
    defimpl Jason.Encoder, for: __MODULE__ do
      def encode(value, opts) do
        data = %{
          placement: "#{value.placement}#{if(value.alignment, do: ~s(-#{value.alignment}))}",
          middleware: value.middleware
        }

        Jason.Encode.map(data, opts)
      end
    end
  end

  if Code.ensure_loaded?(JSON.Encoder) do
    defimpl JSON.Encoder, for: __MODULE__ do
      def encode(value, encoder) do
        data = %{
          placement: "#{value.placement}#{if(value.alignment, do: ~s(-#{value.alignment}))}",
          middleware: value.middleware
        }

        JSON.Encoder.encode(data, encoder)
      end
    end
  end
end
