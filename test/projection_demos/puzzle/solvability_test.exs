defmodule ProjectionDemos.Puzzle.SolvabilityTest do
  use ExUnit.Case, async: true

  alias ProjectionDemos.Puzzle.Board

  test "solved 5x5 board is solvable" do
    assert Board.solvable?(Board.solved(5), 5)
  end

  test "single swap of numbered tiles in 5x5 is unsolvable" do
    tiles =
      Board.solved(5)
      |> List.replace_at(0, 2)
      |> List.replace_at(1, 1)

    refute Board.solvable?(tiles, 5)
  end

  test "4x4 solved board is solvable" do
    assert Board.solvable?(Board.solved(4), 4)
  end

  test "4x4 board with one inversion on odd blank row from bottom is unsolvable" do
    tiles =
      Board.solved(4)
      |> List.replace_at(13, 15)
      |> List.replace_at(14, 14)

    refute Board.solvable?(tiles, 4)
  end
end
