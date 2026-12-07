defmodule AdventOfCode2026.Day06 do
  @moduledoc "Advent of Code 2026 - Day 6."
  @behaviour AdventOfCode2026.Day

  @impl true
  def part1(input) do
    nodes =
      input
      |> String.split(~r/\R/, trim: true)
      |> Enum.reduce(%{}, fn line, graph ->
        [parent, children] = String.split(line, "-", parts: 2)

        Enum.reduce(String.split(children, ",", trim: true), graph, fn child, graph ->
          graph
          |> Map.update(parent, [child], &Enum.uniq([child | &1]))
          |> Map.update(child, [parent], &Enum.uniq([parent | &1]))
        end)
      end)

    # |> IO.inspect(label: "Nodes")

    Range.new(1, 100)
    |> Enum.reduce_while(nodes, fn _iteration, current_nodes ->
      if length(current_nodes |> Map.keys()) > 1 do
        edge_nodes =
          current_nodes
          |> Map.filter(fn {_parent, children} -> length(children) < 4 end)
          |> Map.keys()

        # Mix.shell().info("Edge nodes: #{inspect(edge_nodes)}")

        current_nodes =
          edge_nodes
          |> Enum.reduce(current_nodes, fn edge_node, acc ->
            acc
            |> Map.keys()
            |> Enum.reduce(acc, fn parent, acc ->
              Map.update(acc, parent, [], fn existing_children ->
                existing_children -- [edge_node]
              end)
            end)
          end)
          |> Map.drop(edge_nodes)

        # Mix.shell().info("Current nodes: #{inspect(current_nodes)}")

        {:cont, current_nodes}
      else
        {:halt, current_nodes}
      end
    end)
    |> Map.keys()
    |> List.first()
  end

  @impl true
  def part2(input) do
    nodes =
      input
      |> String.split(~r/\R/, trim: true)
      |> Enum.reduce(%{}, fn line, graph ->
        [parent, children] = String.split(line, "-", parts: 2)

        Enum.reduce(String.split(children, ",", trim: true), graph, fn child, graph ->
          graph
          |> Map.update(parent, [child], &Enum.uniq([child | &1]))
          |> Map.update(child, [parent], &Enum.uniq([parent | &1]))
        end)
      end)

    {remaining_nodes, edge_map} =
      Range.new(1, 100)
      |> Enum.reduce_while({nodes, %{}}, fn iteration, {current_nodes, edge_map} ->
        if length(current_nodes |> Map.keys()) > 1 do
          edge_nodes =
            current_nodes
            |> Map.filter(fn {_parent, children} -> length(children) < 4 end)
            |> Map.keys()

          edge_map = Map.put(edge_map, iteration, edge_nodes)

          current_nodes =
            edge_nodes
            |> Enum.reduce(current_nodes, fn edge_node, acc ->
              acc
              |> Map.keys()
              |> Enum.reduce(acc, fn parent, acc ->
                Map.update(acc, parent, [], fn existing_children ->
                  existing_children -- [edge_node]
                end)
              end)
            end)
            |> Map.drop(edge_nodes)

          {:cont, {current_nodes, edge_map}}
        else
          {:halt, {current_nodes, edge_map}}
        end
      end)

    central_node = remaining_nodes |> Map.keys() |> List.first()
    node_map = %{central_node => [0, 0]}
    starting_node = {0, 0, central_node}

    {node_map, _} =
      Range.new(0, 19)
      |> Enum.reduce({node_map, starting_node}, fn i, {starting_node_map, current_corner} ->
        current_edge_nodes = edge_map |> Map.get((edge_map |> Map.keys() |> length()) - i, [])

        current_node_connections =
          Map.get(nodes, current_corner |> elem(2), [])
          |> Enum.filter(fn connection ->
            not Map.has_key?(starting_node_map, connection)
          end)
          |> Enum.map(fn connection ->
            {connection,
             Map.get(nodes, connection, [])
             |> Enum.filter(fn conn -> Enum.member?(current_edge_nodes, conn) end)}
          end)

        # First loop only, find the two nodes that are connected to the next corner
        current_node_connections =
          if i == 0 do
            # Logic for finding the two nodes connected to the next corner
            first_node = current_node_connections |> Enum.at(1)

            second_node =
              current_node_connections
              |> Enum.filter(fn node_conn ->
                first_node != node_conn and
                  node_conn
                  |> elem(1)
                  |> Enum.any?(fn connection ->
                    Enum.member?(elem(first_node, 1), connection)
                  end)
              end)
              |> List.last()

            [first_node, second_node]
          else
            current_node_connections
          end

        # Mix.shell().info(
        #   "Current corner: #{inspect(current_corner)}, Current node connections: #{inspect(current_node_connections)}"
        # )

        # get the shared connection between the two nodes, which is the next corner
        next_corner =
          current_node_connections
          |> Enum.reduce(nil, fn {_node, connections}, acc ->
            if acc == nil do
              connections
            else
              acc |> Enum.find(fn connection -> Enum.member?(connections, connection) end)
            end
          end)

        # Mix.shell().info("Next corner: #{inspect(next_corner)}")

        # Update the starting_node_map with the new corner and its coordinates
        starting_node_map =
          Map.put(
            starting_node_map,
            next_corner,
            [(current_corner |> elem(0)) + 1, (current_corner |> elem(1)) + 1]
          )

        # Update the current_corner to the next corner with its coordinates
        current_corner =
          {(current_corner |> elem(0)) + 1, (current_corner |> elem(1)) + 1, next_corner}

        next_node =
          if i == 0 do
            # First time just take the first node - can't get the direction wrong
            current_node_connections |> List.first() |> elem(0)
          else
            # After the first time, need to confirm we are going the right way

            set_node =
              case Enum.find(starting_node_map, fn {_key, value} ->
                     value == [(current_corner |> elem(0)) - 1, (current_corner |> elem(1)) - 2]
                   end) do
                {key, _value} -> key
                nil -> nil
              end

            set_node_connections = Map.get(nodes, set_node, [])

            # Mix.shell().info(
            #   "Comparing for #{inspect(set_node)}, conns: #{inspect(set_node_connections)}"
            # )

            test_node =
              current_node_connections
              |> Enum.filter(fn {_conn, connections} ->
                Enum.any?(set_node_connections, &(&1 in connections))
              end)
              |> List.first()
              |> elem(0)

            # Mix.shell().info(
            #   "Possible nodes = #{inspect(current_node_connections)}, test_node #{inspect(test_node)}"
            # )

            test_node
          end

        # fill in the rest of the nodes into the starting_node_map with their coordinates
        # Following a square around it, the first node (next_corner) is at x+1, y+1
        # Next is x, y+1, then x-1, y+1 > x-1, y > x-1, y-1 > etc
        {max_x, max_y, _node} = current_corner

        positions =
          (Enum.map(Range.new(max_x - 1, -max_x, -1), fn x -> [x, max_y] end) ++
             Enum.map(Range.new(max_y - 1, -max_y, -1), fn y -> [-max_x, y] end) ++
             Enum.map(Range.new(-max_x + 1, max_x, 1), fn x -> [x, -max_y] end) ++
             Enum.map(Range.new(-max_y + 1, max_y - 1, 1), fn y -> [max_x, y] end))
          |> Enum.reject(&(&1 == [1, 1]))

        # Mix.shell().info("Curren Edge: #{inspect(current_edge_nodes)}")

        {starting_node_map, _} =
          positions
          |> Enum.reduce({starting_node_map, next_node}, fn [x, y],
                                                            {internal_node_map, node_to_place} ->
            internal_node_map =
              Map.put(
                internal_node_map,
                node_to_place,
                [x, y]
              )

            next_node_after_test =
              Map.get(nodes, node_to_place)
              |> Enum.filter(fn conn -> not Map.has_key?(internal_node_map, conn) end)
              |> Enum.filter(fn conn -> Enum.member?(current_edge_nodes, conn) end)
              |> List.first()

            # Mix.shell().info(
            #   "Placed #{node_to_place}, next node #{inspect(next_node_after_test)} @ #{inspect([x, y])}"
            # )

            {internal_node_map, next_node_after_test}
          end)

        {starting_node_map, current_corner}
      end)

    node_1 = Map.get(node_map, "1", [])
    node_2 = Map.get(node_map, "2", [])
    node_3 = Map.get(node_map, "3", [])
    node_2026 = Map.get(node_map, "2026", [])

    # ... sod it do it by hand
    IO.inspect(node_1, charlists: :as_lists)
    IO.inspect(node_2, charlists: :as_lists)
    IO.inspect(node_3, charlists: :as_lists)
    IO.inspect(node_2026, charlists: :as_lists)
    [node_1, node_2, node_3, node_2026]
  end
end
