defmodule AdventOfCode2026.Day01 do
  @moduledoc "Advent of Code 2026 - Day 1."
  @behaviour AdventOfCode2026.Day

  @impl true
  def part1(input) do
    ids =
      input
      |> String.split("\r\n")
      |> Enum.map(&String.to_integer/1)

    counts =
      Enum.reduce(ids, %{}, fn number, counts ->
        Map.update(counts, number, 1, &(&1 + 1))
      end)

    counts
    |> Enum.sort_by(fn {_key, value} -> value end, :desc)
    |> Enum.take(3)
    |> Enum.map(fn {key, _value} -> key end)
    |> Enum.product()
  end

  @impl true
  def part2(input) do
    ids =
      input
      |> String.split("\r\n")
      |> Enum.map(&String.to_integer/1)

    counts =
      Enum.reduce(ids, %{}, fn number, counts ->
        Map.update(counts, number, 1, &(&1 + 1))
      end)

    counts
    |> Enum.sort_by(fn {_key, value} -> value end, :asc)
    |> Enum.take(3)
    |> Enum.map(fn {key, _value} -> key end)
    |> Enum.product()
  end
end
