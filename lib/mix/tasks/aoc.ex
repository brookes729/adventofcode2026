defmodule Mix.Tasks.Aoc do
  use Mix.Task

  @shortdoc "Runs an Advent of Code day solution"

  @impl true
  def run(args) do
    Mix.Task.run("app.start")

    case args do
      [day] -> parse_and_run(day, nil, false)
      [day, "test"] -> parse_and_run(day, nil, true)
      [day, part] -> parse_and_run(day, part, false)
      [day, part, "test"] -> parse_and_run(day, part, true)
      _ -> Mix.raise("Usage: mix aoc DAY [PART] [test], where DAY is 1-25 and PART is 1 or 2")
    end
  end

  defp parse_and_run(day_arg, part_arg, test?) do
    with {day, ""} <- Integer.parse(day_arg),
         true <- day in 1..25 do
      run_day(day, part_arg, test?)
    else
      _ -> Mix.raise("DAY must be 1-25")
    end
  end

  defp run_day(day, nil, test?) do
    run_part(day, 1, test?)
    run_part(day, 2, test?)
  end

  defp run_day(day, part_arg, test?) do
    case Integer.parse(part_arg) do
      {part, ""} when part in [1, 2] -> run_part(day, part, test?)
      _ -> Mix.raise("PART must be 1 or 2")
    end
  end

  defp run_part(day, part, test?) do
    input = AdventOfCode2026.Input.read!(day, test?)
    padded_day = day |> Integer.to_string() |> String.pad_leading(2, "0")
    module = Module.concat(AdventOfCode2026, "Day#{padded_day}")

    unless Code.ensure_loaded?(module),
      do: Mix.raise("No solution module found: #{inspect(module)}")

    result = apply(module, :"part#{part}", [input])
    Mix.shell().info("Day #{day}, part #{part}: #{inspect(result)}")
  end
end
