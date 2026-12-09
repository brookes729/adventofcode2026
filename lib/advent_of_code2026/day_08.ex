defmodule AdventOfCode2026.Day08 do
  @moduledoc "Advent of Code 2026 - Day 8."
  @behaviour AdventOfCode2026.Day

  @impl true
  def part1(input) do
    [start_seed, start, length] =
      input
      |> String.split("\r\n")
      |> Enum.map(fn line -> line |> String.split(": ") |> List.last() end)

    [start, length] = [String.to_integer(start), String.to_integer(length)]

    Range.new(1, 100)
    |> Enum.reduce_while(start_seed |> String.graphemes(), fn step, seed ->
      seed = seed ++ (seed |> Enum.slice(step - 1, step) |> Enum.reverse())

      # Mix.shell().info("Step #{step}: #{inspect(seed |> Enum.join())}")

      if seed |> length() < start + length do
        {:cont, seed}
      else
        {:halt, seed}
      end
    end)
    |> Enum.slice(start - 1, length)
    |> Enum.join()
  end

  @spec find_char(list(), any()) :: any()
  def find_char(start_seed, char_pos) do
    if char_pos < start_seed |> length() do
      start_seed |> Enum.at(char_pos)
    else
      # Triangular numbers
      step = floor((:math.sqrt(8 * (char_pos - length(start_seed)) + 1) - 1) / 2)

      previous_step_length = floor(step * (step + 1) / 2 + length(start_seed))

      matching_char = step + step - (char_pos - previous_step_length)

      # Mix.shell().info(
      #   "Char pos: #{char_pos + 1}, after step: #{step} Previous step length: #{previous_step_length} match => #{matching_char}"
      # )

      find_char(start_seed, matching_char)
    end
  end

  @impl true
  def part2(input) do
    [start_seed, start, length] =
      input
      |> String.split("\r\n")
      |> Enum.map(fn line -> line |> String.split(": ") |> List.last() end)

    [start, length] = [String.to_integer(start) + 100_000_000_000_000, String.to_integer(length)]

    Range.new(start - 1, start - 1 + length - 1)
    |> Enum.reduce("", fn i, output ->
      output <> find_char(start_seed |> String.graphemes(), i)
    end)
  end
end
