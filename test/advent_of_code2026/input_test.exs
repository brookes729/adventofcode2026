defmodule AdventOfCode2026.InputTest do
  use ExUnit.Case

  alias AdventOfCode2026.Input

  test "formats day filenames" do
    assert Input.day_filename(1) == "inputs/day_01.txt"
    assert Input.day_filename(25) == "inputs/day_25.txt"
  end

  test "formats test input filenames" do
    assert Input.day_filename(1, true) == "inputs/day_01_test.txt"
    assert Input.day_filename(25, true) == "inputs/day_25_test.txt"
  end
end
