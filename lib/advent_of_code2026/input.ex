defmodule AdventOfCode2026.Input do
  @moduledoc "Loads local puzzle input files."

  def read!(day, test? \\ false) do
    day
    |> day_filename(test?)
    |> File.read!()
    |> String.trim_trailing()
  end

  def day_filename(day, test? \\ false) do
    padded_day = day |> Integer.to_string() |> String.pad_leading(2, "0")
    suffix = if test?, do: "_test", else: ""
    Path.join(["inputs", "day_#{padded_day}#{suffix}.txt"])
  end
end
