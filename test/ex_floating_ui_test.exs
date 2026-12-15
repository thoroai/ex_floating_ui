defmodule ExFloatingUITest do
  use ExUnit.Case, async: true

  alias ExFloatingUI.Trigger

  test "a configuration encodes as the hook reads it" do
    config = %{ExFloatingUI.dropdown() | strategy: :fixed}

    assert config |> JSON.encode!() |> JSON.decode!() == %{
             "placement" => "bottom-end",
             "strategy" => "fixed",
             "middleware" => %{
               "data" => %{"offset" => %{"mainAxis" => 10, "crossAxis" => 15}, "flip" => true},
               "order" => ["offset", "flip"]
             }
           }
  end

  test "a trigger encodes its events with their delays, and the target as no selector" do
    assert :target |> Trigger.hover() |> JSON.encode!() |> JSON.decode!() == %{
             "trigger" => nil,
             "events" => [
               %{"event" => "enter", "action" => "show", "delay" => 200},
               %{"event" => "leave", "action" => "hide", "delay" => 0}
             ]
           }
  end
end
