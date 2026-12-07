defmodule AdventOfCode2026.Day07 do
  @moduledoc "Advent of Code 2026 - Day 7."
  @behaviour AdventOfCode2026.Day

  @impl true
  def part1(input) do
    instructions =
      input
      |> String.split("\r\n")
      |> Enum.reduce(%{}, fn line, output ->
        case Regex.run(~r/^(\w+) is at ([+-]?\d+),([+-]?\d+)$/, line) do
          [_, name, x, y] ->
            Map.update(
              output,
              name,
              [{:at, String.to_integer(x), String.to_integer(y)}],
              fn existing -> existing ++ [{:at, String.to_integer(x), String.to_integer(y)}] end
            )

          nil ->
            case Regex.run(~r/^(\w+) is ([+-]?\d+),([+-]?\d+) from (\w+)$/, line) do
              [_, name, dx, dy, base] ->
                Map.update(
                  output,
                  name,
                  [{:offset, String.to_integer(dx), String.to_integer(dy), base}],
                  fn existing ->
                    existing ++ [{:offset, String.to_integer(dx), String.to_integer(dy), base}]
                  end
                )

              nil ->
                case Regex.run(~r/^(\w+) is between (\w+) and (\w+)$/, line) do
                  [_, name, left, right] ->
                    Map.update(output, name, [{:between, left, right}], fn existing ->
                      existing ++ [{:between, left, right}]
                    end)

                  nil ->
                    raise ArgumentError, "Unrecognized line: #{line}"
                end
            end
        end
      end)

    locate("SHOVEL", instructions, %{}, [])
    |> elem(0)
  end

  def locate_with_linear_solver(input, target, mapped_values \\ %{}) do
    case Map.get(mapped_values, target) do
      [x, y] when is_number(x) and is_number(y) ->
        [x, y]

      _ ->
        solve_location_with_linear_solver(input, target, mapped_values)
    end
  end

  defp solve_location_with_linear_solver(input, target, mapped_values) do
    constraints =
      input
      |> String.split(~r/\R/, trim: true)
      |> Enum.map(&parse_constraint/1)

    all_nodes =
      constraints
      |> Enum.flat_map(&constraint_nodes/1)
      |> Enum.uniq()

    unless target in all_nodes do
      raise ArgumentError, "No definition or reference for location #{inspect(target)}"
    end

    connected_nodes = find_connected_nodes(constraints, target)

    constraints =
      Enum.filter(constraints, fn constraint ->
        Enum.all?(constraint_nodes(constraint), &MapSet.member?(connected_nodes, &1))
      end)

    nodes = connected_nodes |> MapSet.to_list() |> Enum.sort()

    known_coordinates =
      Enum.reduce(nodes, %{}, fn node, acc ->
        case Map.get(mapped_values, node) do
          [x, y] when is_number(x) and is_number(y) -> Map.put(acc, node, [x, y])
          _ -> acc
        end
      end)

    known_coordinates = propagate_known_coordinates(constraints, known_coordinates)

    case Map.fetch(known_coordinates, target) do
      {:ok, [x, y]} ->
        [normalize_coordinate(x), normalize_coordinate(y)]

      :error ->
        solve_unknown_component(constraints, known_coordinates, target)
    end
  end

  defp propagate_known_coordinates(constraints, known_coordinates) do
    {known_coordinates, changed?} =
      Enum.reduce(constraints, {known_coordinates, false}, fn constraint,
                                                              {known_coordinates, changed?} ->
        {coefficients, x, y} = constraint_equation(constraint)
        {known_x, known_y} = known_contribution(coefficients, known_coordinates)

        unknown_coefficients =
          Enum.filter(coefficients, fn {node, coefficient} ->
            coefficient != 0 and not Map.has_key?(known_coordinates, node)
          end)

        case unknown_coefficients do
          [] ->
            ensure_consistent_equation!(x - known_x, y - known_y)
            {known_coordinates, changed?}

          [{node, coefficient}] ->
            coordinate = [
              normalize_coordinate((x - known_x) / coefficient),
              normalize_coordinate((y - known_y) / coefficient)
            ]

            {Map.put(known_coordinates, node, coordinate), true}

          _ ->
            {known_coordinates, changed?}
        end
      end)

    if changed? do
      propagate_known_coordinates(constraints, known_coordinates)
    else
      known_coordinates
    end
  end

  defp solve_unknown_component(constraints, known_coordinates, target) do
    adjacency =
      Enum.reduce(constraints, %{}, fn constraint, graph ->
        {coefficients, _x, _y} = constraint_equation(constraint)

        unknown_nodes =
          coefficients
          |> Enum.filter(fn {node, coefficient} ->
            coefficient != 0 and not Map.has_key?(known_coordinates, node)
          end)
          |> Enum.map(&elem(&1, 0))

        Enum.reduce(unknown_nodes, graph, fn node, graph ->
          neighbors = Enum.reject(unknown_nodes, &(&1 == node))
          Map.update(graph, node, neighbors, &Enum.uniq(&1 ++ neighbors))
        end)
      end)

    connected_nodes = traverse_connected_nodes([target], adjacency, MapSet.new())
    nodes = connected_nodes |> MapSet.to_list() |> Enum.sort()
    target_index = Enum.find_index(nodes, &(&1 == target))

    relevant_constraints =
      Enum.filter(constraints, fn constraint ->
        {coefficients, _x, _y} = constraint_equation(constraint)

        Enum.any?(coefficients, fn {node, coefficient} ->
          coefficient != 0 and MapSet.member?(connected_nodes, node)
        end)
      end)

    {rows, x_values, y_values} =
      Enum.reduce(relevant_constraints, {[], [], []}, fn constraint, {rows, x_values, y_values} ->
        {coefficients, x, y} = constraint_equation(constraint)
        {known_x, known_y} = known_contribution(coefficients, known_coordinates)
        row = Enum.map(nodes, &Map.get(coefficients, &1, 0))

        {
          rows ++ [row],
          x_values ++ [x - known_x],
          y_values ++ [y - known_y]
        }
      end)

    [
      solve_equations(rows, x_values, target_index),
      solve_equations(rows, y_values, target_index)
    ]
  end

  defp known_contribution(coefficients, known_coordinates) do
    Enum.reduce(coefficients, {0, 0}, fn {node, coefficient}, {sum_x, sum_y} ->
      case Map.get(known_coordinates, node) do
        [x, y] -> {sum_x + coefficient * x, sum_y + coefficient * y}
        nil -> {sum_x, sum_y}
      end
    end)
  end

  defp ensure_consistent_equation!(x_residual, y_residual) do
    if abs(x_residual) > 1.0e-8 or abs(y_residual) > 1.0e-8 do
      raise ArgumentError, "The location equations are inconsistent"
    end
  end

  defp constraint_nodes({:at, name, _x, _y}), do: [name]
  defp constraint_nodes({:offset, name, _dx, _dy, base}), do: [name, base]
  defp constraint_nodes({:between, name, left, right}), do: [name, left, right]

  defp find_connected_nodes(constraints, target) do
    adjacency =
      Enum.reduce(constraints, %{}, fn constraint, graph ->
        nodes = constraint_nodes(constraint) |> Enum.uniq()

        Enum.reduce(nodes, graph, fn node, graph ->
          neighbors = Enum.reject(nodes, &(&1 == node))
          Map.update(graph, node, neighbors, &Enum.uniq(&1 ++ neighbors))
        end)
      end)

    traverse_connected_nodes([target], adjacency, MapSet.new())
  end

  defp traverse_connected_nodes([], _adjacency, visited), do: visited

  defp traverse_connected_nodes([node | pending], adjacency, visited) do
    if MapSet.member?(visited, node) do
      traverse_connected_nodes(pending, adjacency, visited)
    else
      neighbors = Map.get(adjacency, node, [])

      traverse_connected_nodes(
        neighbors ++ pending,
        adjacency,
        MapSet.put(visited, node)
      )
    end
  end

  defp parse_constraint(line) do
    case Regex.run(~r/^(\w+) is at ([+-]?\d+),([+-]?\d+)$/, line) do
      [_, name, x, y] ->
        {:at, name, String.to_integer(x), String.to_integer(y)}

      nil ->
        case Regex.run(~r/^(\w+) is ([+-]?\d+),([+-]?\d+) from (\w+)$/, line) do
          [_, name, dx, dy, base] ->
            {:offset, name, String.to_integer(dx), String.to_integer(dy), base}

          nil ->
            case Regex.run(~r/^(\w+) is between (\w+) and (\w+)$/, line) do
              [_, name, left, right] -> {:between, name, left, right}
              nil -> raise ArgumentError, "Unrecognized line: #{inspect(line)}"
            end
        end
    end
  end

  defp constraint_equation({:at, name, x, y}) do
    {%{name => 1}, x, y}
  end

  defp constraint_equation({:offset, name, dx, dy, base}) do
    coefficients =
      [{name, 1}, {base, -1}]
      |> Enum.reduce(%{}, fn {node, coefficient}, acc ->
        Map.update(acc, node, coefficient, &(&1 + coefficient))
      end)

    {coefficients, dx, dy}
  end

  defp constraint_equation({:between, name, left, right}) do
    coefficients =
      [{name, 2}, {left, -1}, {right, -1}]
      |> Enum.reduce(%{}, fn {node, coefficient}, acc ->
        Map.update(acc, node, coefficient, &(&1 + coefficient))
      end)

    {coefficients, 0, 0}
  end

  defp solve_equations(rows, values, target_index) do
    if length(rows) * length(hd(rows)) > 20_000 do
      solve_sparse_target(rows, values, target_index)
    else
      solve_with_nx(rows, values, target_index)
    end
  end

  defp solve_with_nx(rows, values, target_index) do
    matrix = Nx.tensor(rows, type: {:f, 64})
    right_hand_side = Nx.tensor(values, type: {:f, 64})

    full_rank = matrix |> Nx.LinAlg.matrix_rank() |> Nx.to_number()

    without_target_rank =
      if length(hd(rows)) == 1 do
        0
      else
        rows
        |> Enum.map(&List.delete_at(&1, target_index))
        |> Nx.tensor(type: {:f, 64})
        |> Nx.LinAlg.matrix_rank()
        |> Nx.to_number()
      end

    if full_rank == without_target_rank do
      raise ArgumentError, "The requested location is not uniquely determined by the input"
    end

    solution = Nx.LinAlg.least_squares(matrix, right_hand_side)
    residual = Nx.subtract(Nx.dot(matrix, solution), right_hand_side)
    max_error = residual |> Nx.abs() |> Nx.reduce_max() |> Nx.to_number()
    value_scale = values |> Enum.map(&abs/1) |> Enum.max(fn -> 1 end) |> max(1)

    if max_error > 1.0e-8 * value_scale do
      raise ArgumentError, "The location equations are inconsistent"
    end

    solution
    |> Nx.to_flat_list()
    |> Enum.at(target_index)
    |> normalize_coordinate()
  end

  defp solve_sparse_target(rows, values, target_index) do
    sparse_rows =
      Enum.zip(rows, values)
      |> Enum.map(fn {row, value} ->
        target_coefficient = Enum.at(row, target_index)

        coefficients =
          row
          |> Enum.with_index()
          |> Enum.reject(fn {coefficient, index} ->
            index == target_index or coefficient == 0
          end)
          |> Map.new(fn {coefficient, index} -> {index, coefficient} end)

        {coefficients, target_coefficient, value}
      end)

    columns =
      0..(length(hd(rows)) - 1)
      |> Enum.reject(&(&1 == target_index))
      |> Enum.sort_by(fn column ->
        Enum.count(rows, &(Enum.at(&1, column) != 0))
      end)

    {sparse_rows, pivot_row} = eliminate_sparse_columns(sparse_rows, columns, 0)

    residual_rows = Enum.drop(sparse_rows, pivot_row)

    target_values =
      Enum.flat_map(residual_rows, fn {coefficients, target_coefficient, value} ->
        if map_size(coefficients) == 0 and abs(target_coefficient) > 1.0e-10 do
          [value / target_coefficient]
        else
          if map_size(coefficients) == 0 and abs(value) > 1.0e-8 do
            raise ArgumentError, "The location equations are inconsistent"
          end

          []
        end
      end)

    case target_values do
      [] ->
        raise ArgumentError, "The requested location is not uniquely determined by the input"

      [value | rest] ->
        if Enum.any?(rest, &(abs(&1 - value) > 1.0e-8)) do
          raise ArgumentError, "The location equations are inconsistent"
        end

        normalize_coordinate(value)
    end
  end

  defp eliminate_sparse_columns(rows, [], pivot_row), do: {rows, pivot_row}

  defp eliminate_sparse_columns(rows, [column | remaining_columns], pivot_row) do
    candidate_rows =
      rows
      |> Enum.with_index()
      |> Enum.filter(fn {{coefficients, _target, _value}, index} ->
        index >= pivot_row and Map.get(coefficients, column, 0) != 0
      end)

    case candidate_rows do
      [] ->
        eliminate_sparse_columns(rows, remaining_columns, pivot_row)

      candidates ->
        {pivot, pivot_index} =
          Enum.min_by(candidates, fn {{coefficients, _target, _value}, _index} ->
            map_size(coefficients)
          end)

        rows = List.replace_at(rows, pivot_index, Enum.at(rows, pivot_row))
        rows = List.replace_at(rows, pivot_row, pivot)
        {pivot_coefficients, pivot_target, pivot_value} = pivot
        pivot_scale = Map.fetch!(pivot_coefficients, column)

        pivot =
          {
            Map.new(pivot_coefficients, fn {key, value} -> {key, value / pivot_scale} end),
            pivot_target / pivot_scale,
            pivot_value / pivot_scale
          }

        rows = List.replace_at(rows, pivot_row, pivot)
        rows = eliminate_sparse_rows(rows, pivot_row + 1, column, pivot)

        eliminate_sparse_columns(rows, remaining_columns, pivot_row + 1)
    end
  end

  defp eliminate_sparse_rows(rows, index, _column, _pivot) when index >= length(rows),
    do: rows

  defp eliminate_sparse_rows(rows, index, column, {pivot_coefficients, pivot_target, pivot_value}) do
    {coefficients, target, value} = Enum.at(rows, index)
    scale = Map.get(coefficients, column, 0)

    row =
      if scale == 0 do
        {coefficients, target, value}
      else
        coefficients =
          Enum.reduce(pivot_coefficients, coefficients, fn {key, pivot_coefficient}, acc ->
            next_value = Map.get(acc, key, 0) - scale * pivot_coefficient

            if abs(next_value) < 1.0e-10 do
              Map.delete(acc, key)
            else
              Map.put(acc, key, next_value)
            end
          end)

        {coefficients, target - scale * pivot_target, value - scale * pivot_value}
      end

    rows
    |> List.replace_at(index, row)
    |> eliminate_sparse_rows(index + 1, column, {pivot_coefficients, pivot_target, pivot_value})
  end

  defp normalize_coordinate(value) do
    nearest_integer = round(value)

    if abs(value - nearest_integer) < 1.0e-9 do
      nearest_integer
    else
      value
    end
  end

  def locate(location, instructions, visited_nodes_values, visited_nodes) do
    priority = %{:at => 0, :offset => 1, :between => 2, :after => 3}

    instruction_list =
      Map.get(instructions, location)
      |> Enum.sort_by(fn instruction ->
        Map.fetch!(priority, elem(instruction, 0))
      end)

    if Enum.member?(visited_nodes, location) do
      {[], visited_nodes_values}
    else
      if Map.has_key?(visited_nodes_values, location) do
        {Map.get(visited_nodes_values, location), visited_nodes_values}
      else
        visited_nodes = visited_nodes ++ [location]

        # IO.inspect(
        #   "Visiting #{location}, visited_nodes_values: #{inspect(visited_nodes_values)} vistited_node length #{length(visited_nodes)}"
        # )

        # Process.sleep(100)

        {output, visited_nodes_values} =
          instruction_list
          |> Enum.reduce_while({[], visited_nodes_values}, fn instruction,
                                                              {_previous_out, visited_nodes_value} ->
            case instruction do
              {:at, x, y} ->
                {:halt, {[x, y], visited_nodes_value}}

              {:offset, dx, dy, base} ->
                {base_location, new_map} =
                  locate(base, instructions, visited_nodes_value, visited_nodes)

                visited_nodes_value =
                  Map.merge(visited_nodes_value, new_map)

                if base_location == [] do
                  {:cont, {[], visited_nodes_value}}
                else
                  {:halt,
                   {[(base_location |> List.first()) + dx, (base_location |> List.last()) + dy],
                    visited_nodes_value}}
                end

              {:between, left, right} ->
                {left_location, new_map} =
                  locate(left, instructions, visited_nodes_value, visited_nodes)

                visited_nodes_value =
                  Map.merge(visited_nodes_value, new_map)

                {right_location, new_map} =
                  locate(right, instructions, visited_nodes_value, visited_nodes)

                visited_nodes_value =
                  Map.merge(visited_nodes_value, new_map)

                if left_location == [] or right_location == [] do
                  {:cont, {[], visited_nodes_value}}
                else
                  {:halt,
                   {[
                      div((left_location |> List.first()) + (right_location |> List.first()), 2),
                      div((left_location |> List.last()) + (right_location |> List.last()), 2)
                    ], visited_nodes_value}}
                end

              {:after, mid, far} ->
                {mid_location, new_map} =
                  locate(mid, instructions, visited_nodes_value, visited_nodes)

                visited_nodes_value =
                  Map.merge(visited_nodes_value, new_map)

                {far_location, new_map} =
                  locate(far, instructions, visited_nodes_value, visited_nodes)

                visited_nodes_value =
                  Map.merge(visited_nodes_value, new_map)

                if mid_location == [] or far_location == [] do
                  {:cont, {[], visited_nodes_value}}
                else
                  x_dif = (far_location |> List.first()) - (mid_location |> List.first())
                  new_x = (far_location |> List.first()) - 2 * x_dif
                  y_dif = (far_location |> List.last()) - (mid_location |> List.last())
                  new_y = (far_location |> List.last()) - 2 * y_dif

                  {:halt,
                   {[
                      new_x,
                      new_y
                    ], visited_nodes_value}}
                end

              _ ->
                raise "Unknown Instruction #{instruction}"
            end
          end)

        visited_nodes_value = Map.put(visited_nodes_values, location, output)

        # IO.inspect(
        #   "Leaving #{location}, node values: #{inspect(visited_nodes_value)} vistited_node length #{length(visited_nodes)}"
        # )

        {output, visited_nodes_value}
      end
    end
  end

  @impl true
  def part2(input) do
    instructions =
      input
      |> String.split("\r\n")
      |> Enum.reduce(%{}, fn line, output ->
        case Regex.run(~r/^(\w+) is at ([+-]?\d+),([+-]?\d+)$/, line) do
          [_, name, x, y] ->
            Map.update(
              output,
              name,
              [{:at, String.to_integer(x), String.to_integer(y)}],
              fn existing -> existing ++ [{:at, String.to_integer(x), String.to_integer(y)}] end
            )

          nil ->
            case Regex.run(~r/^(\w+) is ([+-]?\d+),([+-]?\d+) from (\w+)$/, line) do
              [_, name, dx, dy, base] ->
                Map.update(
                  Map.update(
                    output,
                    base,
                    [{:offset, -String.to_integer(dx), -String.to_integer(dy), name}],
                    fn existing ->
                      existing ++
                        [{:offset, -String.to_integer(dx), -String.to_integer(dy), name}]
                    end
                  ),
                  name,
                  [{:offset, String.to_integer(dx), String.to_integer(dy), base}],
                  fn existing ->
                    existing ++ [{:offset, String.to_integer(dx), String.to_integer(dy), base}]
                  end
                )

              nil ->
                case Regex.run(~r/^(\w+) is between (\w+) and (\w+)$/, line) do
                  [_, name, left, right] ->
                    Map.update(
                      Map.update(
                        Map.update(output, right, [{:after, name, left}], fn existing ->
                          existing ++ [{:after, name, left}]
                        end),
                        left,
                        [{:after, name, right}],
                        fn existing -> existing ++ [{:after, name, right}] end
                      ),
                      name,
                      [{:between, left, right}],
                      fn existing ->
                        existing ++ [{:between, left, right}]
                      end
                    )

                  nil ->
                    raise ArgumentError, "Unrecognized line: #{line}"
                end
            end
        end
      end)

    mapped_value =
      instructions
      |> Map.keys()
      |> Enum.reduce(%{}, fn node, mapped_values ->
        {_, mapped_values} = locate(node, instructions, mapped_values, [])
        mapped_values
      end)

    # mapped_value
    # |> Map.filter(fn {_k, v} -> v != [] end)
    # |> Enum.each(fn {k, v} -> Mix.shell().info(inspect({k, v})) end)

    Mix.shell().info(
      inspect(
        mapped_value
        |> Map.filter(fn {_k, v} -> v != [] end)
        |> Map.keys()
        |> length()
      )
    )

    Map.get(mapped_value, "X")

    locate_with_linear_solver(input, "X", mapped_value)
  end
end
