# AdventOfCode2026

Elixir setup for Advent of Code 2026.

## Setup

Put each puzzle input in `inputs/day_XX.txt`, for example `inputs/day_01.txt`.

Create a solution module at `lib/advent_of_code2026/day_XX.ex` that implements
`part1/1` and `part2/1`, then run:

```powershell
mix aoc 1
mix aoc 1 2
mix aoc 1 test
mix aoc 1 2 test
```

Running `mix aoc 1` executes both parts. `mix aoc 1 2` executes only part 2.
Append `test` to load `inputs/day_XX_test.txt` instead of `inputs/day_XX.txt`.

## Tests

```powershell
mix test
mix format
```

