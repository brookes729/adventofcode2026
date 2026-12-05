defmodule AdventOfCode2026.Day05 do
  @moduledoc "Advent of Code 2026 - Day 5."
  @behaviour AdventOfCode2026.Day

  @impl true
  def part1(input) do
    buttons =
      Regex.scan(~r/\[(.*?)\]/, input, capture: :all_but_first)
      |> Enum.map(fn [button] -> button end)

    start_state = [0]

    one_press_states =
      buttons
      |> Enum.reduce(start_state, fn button, states ->
        (states ++ button_press(button, start_state)) |> Enum.uniq()
      end)

    # Mix.shell().info("1 press: #{inspect(one_press_states |> Enum.sort())}")

    two_press_states =
      buttons
      |> Enum.reduce(one_press_states, fn button, states ->
        (states ++ button_press(button, one_press_states)) |> Enum.uniq()
      end)

    # Mix.shell().info("2 press: #{inspect(two_press_states |> Enum.sort())}")

    three_press_states =
      buttons
      |> Enum.reduce(two_press_states, fn button, states ->
        (states ++ button_press(button, two_press_states)) |> Enum.uniq()
      end)

    # Mix.shell().info("3 press: #{inspect(three_press_states |> Enum.sort())}")

    three_press_states |> Enum.sum()
  end

  def button_press(button, start_state) do
    new_state =
      cond do
        String.match?(button, ~r/^[0-9]$/) ->
          button_value = String.to_integer(button)

          start_state
          |> Enum.reduce([], fn val, state ->
            new_value =
              if val == 0 do
                button_value
              else
                String.to_integer(Integer.to_string(val) <> Integer.to_string(button_value))
              end

            if state |> Enum.member?(new_value) || new_value >= 10000 do
              state
            else
              state ++ [new_value]
            end
          end)

        String.match?(button, ~r/^\*[0-9]$/) ->
          button_value = String.to_integer(String.replace(button, "*", ""))

          start_state
          |> Enum.reduce([], fn val, state ->
            new_value = val * button_value

            if state |> Enum.member?(new_value) || new_value >= 10000 do
              state
            else
              state ++ [new_value]
            end
          end)

        String.match?(button, ~r/^\/[0-9]$/) ->
          button_value = String.to_integer(String.replace(button, "/", ""))

          start_state
          |> Enum.reduce([], fn val, state ->
            new_value = div(val, button_value)

            if state |> Enum.member?(new_value) || new_value >= 10000 do
              state
            else
              state ++ [new_value]
            end
          end)

        String.match?(button, ~r/^[0-9]->[0-9]$/) ->
          button_value_start = String.to_integer(String.first(button))
          button_value_end = String.to_integer(String.last(button))

          start_state
          |> Enum.reduce([], fn val, state ->
            new_value =
              String.to_integer(
                String.replace(
                  Integer.to_string(val),
                  Integer.to_string(button_value_start),
                  Integer.to_string(button_value_end)
                )
              )

            if state |> Enum.member?(new_value) || new_value >= 10000 do
              state
            else
              state ++ [new_value]
            end
          end)

        String.match?(button, ~r/^oct$/) ->
          start_state
          |> Enum.reduce([], fn val, state ->
            new_value = Integer.to_string(val, 8) |> String.to_integer()

            if state |> Enum.member?(new_value) || new_value >= 10000 do
              state
            else
              state ++ [new_value]
            end
          end)

        String.match?(button, ~r/^bksp$/) ->
          start_state
          |> Enum.reduce([], fn val, state ->
            if String.length(Integer.to_string(val)) == 1 do
              state
            else
              new_value =
                Integer.to_string(val)
                |> String.slice(0, String.length(Integer.to_string(val)) - 1)
                |> String.to_integer()

              if state |> Enum.member?(new_value) || new_value >= 10000 do
                state
              else
                state ++ [new_value]
              end
            end
          end)

        true ->
          []
      end

    new_state
  end

  @impl true
  def part2(input) do
    buttons =
      Regex.scan(~r/\[(.*?)\]/, input, capture: :all_but_first)
      |> Enum.map(fn [button] -> button end)

    start_state = [0]

    end_state =
      Range.new(1, 20)
      |> Enum.reduce_while({start_state, start_state}, fn _i,
                                                          {press_start_states, press_new_values} ->
        new_state =
          (press_start_states ++
             (buttons
              |> Enum.reduce(press_new_values, fn button, states ->
                (states ++ button_press(button, press_new_values)) |> Enum.uniq()
              end)))
          |> Enum.uniq()

        new_values = new_state -- press_start_states

        # Mix.shell().info("Press: #{inspect(new_values |> Enum.count())}")

        if new_values == [] do
          {:halt, {new_state, new_values}}
        else
          {:cont, {new_state, new_values}}
        end
      end)

    end_state |> elem(0) |> Enum.sum()
  end
end
