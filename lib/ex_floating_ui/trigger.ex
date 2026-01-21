defmodule ExFloatingUI.Trigger do
  @moduledoc """
  A struct for defining an element that shows, hides, or toggles a floating ui component.

  Triggers tell the `FloatingUI` js hook to attach event listeners to some screen element.
  Providing `nil` or `:target` as the trigger will attach the event listeners to the floating ui's
  defined target. That is either some element a floating ui component has specified, or its parent
  element. Otherwise, a triggers element should be some CSS query selector.

  All actions except for `:show` and `:toggle` ignore any specified delay. The delay for `:toggle`
  only applies when the floating component is toggled to show. This delay is automatically interrupted
  when an event causes the floating component to be hidden before the delay is up, causing the component
  to not be shown.

  ## Examples

    iex> alias ExFloatingUI.Trigger
    iex> %Trigger{trigger: "#my-component", events: [click: :toggle, focus: :show]}
    iex> %Trigger{trigger: :target, events: [enter: %{action: :show, delay: 200}, leave: :hide]}
    iex> %Trigger{trigger: nil, events: [enter: %{action: :toggle, delay: 200}]}
  """
  @enforce_keys [:trigger, :events]
  defstruct [:trigger, :events]

  @type action :: :show | :hide | :toggle

  @typedoc """
  An action with a delay.

  All actions except for `:show` and `:toggle` ignore the delay. The delay for `:toggle`
  only applies when the component is toggled to show.
  """
  @type delayed_action :: %{:action => action(), optional(:delay) => non_neg_integer()}
  @type t :: %__MODULE__{
          trigger: nil | :target | String.t(),
          events: [
            click: action() | delayed_action(),
            clickaway: action() | delayed_action(),
            enter: action() | delayed_action(),
            leave: action() | delayed_action(),
            focus: action() | delayed_action(),
            blur: action() | delayed_action()
          ]
        }

  @doc """
  Constructs a trigger for a client mouse hover.
  """
  @spec hover(:target | String.t() | nil, non_neg_integer()) :: t()
  def hover(target, delay \\ 200) do
    %__MODULE__{trigger: target, events: [enter: %{action: :show, delay: delay}, leave: :hide]}
  end

  if Code.ensure_loaded?(Jason.Encoder) do
    defimpl Jason.Encoder, for: __MODULE__ do
      def encode(value, opts) do
        trigger = if is_nil(value.trigger) or value.trigger == :target, do: nil, else: value.trigger

        data = %{
          trigger: trigger,
          events:
            Enum.map(value.events, fn
              {k, %{action: action} = v} ->
                %{event: k, action: action, delay: v[:delay] || 0}

              {k, v} when is_atom(v) ->
                %{event: k, action: v, delay: 0}
            end)
        }

        Jason.Encode.map(data, opts)
      end
    end
  end

  if Code.ensure_loaded?(JSON.Encoder) do
    defimpl JSON.Encoder, for: __MODULE__ do
      def encode(value, encoder) do
        trigger = if is_nil(value.trigger) or value.trigger == :target, do: nil, else: value.trigger

        data = %{
          trigger: trigger,
          events:
            Enum.map(value.events, fn
              {k, %{action: action} = v} ->
                %{event: k, action: action, delay: v[:delay] || 0}

              {k, v} when is_atom(v) ->
                %{event: k, action: v, delay: 0}
            end)
        }

        JSON.Encoder.encode(data, encoder)
      end
    end
  end
end
