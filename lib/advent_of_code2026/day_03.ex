defmodule AdventOfCode2026.Day03 do
  @moduledoc "Advent of Code 2026 - Day 3."
  @behaviour AdventOfCode2026.Day

  @impl true
  def part1(input) do
    map =
      input
      |> String.split("\r\n")
      |> Enum.with_index()
      |> Enum.map(fn {row, row_index} ->
        String.graphemes(row)
        |> Enum.with_index()
        |> Enum.map(fn {cell, col_index} ->
          {row_index, col_index, cell}
        end)
      end)

    output =
      map
      |> Enum.reduce(0, fn row, row_output ->
        row_output =
          row_output +
            (row
             |> Enum.reduce(0, fn {row_index, col_index, cell}, cell_output ->
               cell_output =
                 if cell == "#" && row_index > 0 && col_index > 0 do
                   cell_output +
                     Enum.reduce(1..min(row_index, col_index), 0, fn test_square_size,
                                                                     test_row_output ->
                       test_cell_1 =
                         map
                         |> Enum.at(row_index)
                         |> Enum.at(col_index - test_square_size)
                         |> elem(2)

                       test_cell_2 =
                         map
                         |> Enum.at(row_index - test_square_size)
                         |> Enum.at(col_index - test_square_size)
                         |> elem(2)

                       test_cell_3 =
                         map
                         |> Enum.at(row_index - test_square_size)
                         |> Enum.at(col_index)
                         |> elem(2)

                       test_row_output =
                         if test_cell_1 == "#" and test_cell_2 == "#" and
                              test_cell_3 == "#" do
                           test_row_output + 1
                         else
                           test_row_output
                         end

                       test_row_output
                     end)
                 else
                   cell_output
                 end

               cell_output
             end))

        row_output
      end)

    output
  end

  @impl true
  def part2(input) do
    map =
      input
      |> String.split("\r\n")
      |> Enum.with_index()
      |> Enum.map(fn {row, row_index} ->
        String.graphemes(row)
        |> Enum.with_index()
        |> Enum.map(fn {cell, col_index} ->
          {row_index, col_index, cell}
        end)
      end)

    node_list =
      input
      |> String.split("\r\n")
      |> Enum.with_index()
      |> Enum.flat_map(fn {row, row_index} ->
        String.graphemes(row)
        |> Enum.with_index()
        |> Enum.map(fn {cell, col_index} ->
          {row_index, col_index, cell}
        end)
        |> Enum.filter(fn {_, _, cell} -> cell == "#" end)
      end)

    output =
      node_list
      |> Enum.reduce(0, fn {start_row_index, start_col_index, _}, count ->
        count =
          count +
            (node_list
             |> Enum.reduce(0, fn {next_row_index, next_col_index, _}, inner_count ->
               inner_count =
                 if next_col_index <= start_col_index || next_row_index < start_row_index ||
                      (next_col_index == start_col_index && next_row_index == start_row_index) do
                   inner_count
                 else
                   dr = next_row_index - start_row_index
                   dc = next_col_index - start_col_index

                   third_row = start_row_index + dr + dc
                   third_col = start_col_index + dc - dr

                   third_cell =
                     if third_row < 0 or third_col < 0 do
                       "."
                     else
                       map
                       |> Enum.at(third_row, [])
                       |> Enum.at(third_col, {nil, nil, "x"})
                       |> elem(2)
                     end

                   fourth_row = start_row_index + dc
                   fourth_col = start_col_index - dr

                   fourth_cell =
                     if fourth_row < 0 or fourth_col < 0 do
                       "."
                     else
                       map
                       |> Enum.at(fourth_row, [])
                       |> Enum.at(fourth_col, {nil, nil, "x"})
                       |> elem(2)
                     end

                   inner_inner_count =
                     if third_cell == "#" && fourth_cell == "#" do
                       inner_count + 1
                     else
                       inner_count
                     end

                   inner_inner_count
                 end

               inner_count
             end))

        count
      end)

    output
  end
end
