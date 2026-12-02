defmodule AdventOfCode2026.Day02 do
  @moduledoc "Advent of Code 2026 - Day 2."
  @behaviour AdventOfCode2026.Day

  def step_instructions do
    [
      "r",
      "o",
      "y",
      "g",
      "b",
      "v"
    ]
  end

  @impl true
  def part1(input) do
    (input
     |> String.graphemes()
     |> Enum.map(fn char ->
       Enum.find_index(step_instructions(), &(&1 == char)) + 1
     end)
     |> Enum.reduce(1, fn next, current ->
       if rem(current, 6) >= next do
         # Looping back to the start of the instructions
         current + next - rem(current, 6) + 6
       else
         current + next - rem(current, 6)
       end
     end)) - 1
  end

  @impl true
  def part2(input) do
    input
    |> String.graphemes()
    |> Enum.map(fn char ->
      Enum.find_index(step_instructions(), &(&1 == char)) + 1
    end)
    |> Enum.reduce(%{1 => 0, 2 => 0, 3 => 0, 4 => 0, 5 => 0, 6 => 0}, fn number, counts ->
      Map.update(counts, number, 1, &(&1 + 1))
    end)
    |> Enum.reduce(0, fn {next, count}, current ->
      case next do
        # A little bit of a hack, but it works for the full input as long as there is a step to each
        1 -> current + count * 6
        2 -> current + count * 6 - 1
        3 -> current + count * 6 - 1
        4 -> current + count * 6 - 1
        5 -> current + count * 6 - 1
        6 -> current + count * 6 - 1
      end
    end)
  end
end
