defmodule AdventOfCode2026.Day04 do
  @moduledoc "Advent of Code 2026 - Day 4."
  @behaviour AdventOfCode2026.Day

  @impl true
  def part1(input) do
    input
    |> String.split("\r\n", trim: true)
    |> Enum.reduce(0, fn line, instruction_count ->
      instruction_count +
        (Range.new(1, String.length(line))
         |> Enum.reduce_while(nil, fn i, _ ->
           nth_character_map =
             line
             |> String.graphemes()
             |> Enum.with_index()
             |> Enum.reduce(%{}, fn {character, index}, map ->
               Map.update(map, rem(index, i), [character], &(&1 ++ [character]))
             end)

           nth_character_map =
             Map.new(nth_character_map, fn {k, v} ->
               {k, Enum.filter(Enum.uniq(v), &(&1 != "?"))}
             end)

           if Enum.all?(nth_character_map, fn {_k, v} -> length(v) < 2 end) do
             # Mix.shell().info("Line: #{line} - Instruction #{i} - Best Count: #{i}")
             {:halt, i}
           else
             {:cont, nil}
           end
         end))
    end)
  end

  @impl true
  def part2(input) do
    line = input |> String.split("\r\n", trim: true) |> Enum.join()

    Range.new(1, String.length(line))
    |> Enum.reduce_while(nil, fn i, _ ->
      nth_character_map =
        line
        |> String.graphemes()
        |> Enum.with_index()
        |> Enum.reduce(%{}, fn {character, index}, map ->
          Map.update(map, rem(index, i), [character], &(&1 ++ [character]))
        end)

      nth_character_map =
        Map.new(nth_character_map, fn {k, v} ->
          {k, Enum.filter(Enum.uniq(v), &(&1 != "?"))}
        end)

      if Enum.all?(nth_character_map, fn {_k, v} -> length(v) < 2 end) do
        # Mix.shell().info("Line: #{line} - Instruction #{i} - Best Count: #{i}")
        {:halt, i}
      else
        {:cont, nil}
      end
    end)
  end
end
