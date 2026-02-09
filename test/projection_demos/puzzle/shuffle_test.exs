defmodule ProjectionDemos.Puzzle.ShuffleTest do
  use ExUnit.Case, async: true

  alias ProjectionDemos.Puzzle.Board

  test "produces a board with all tiles present" do
    tiles = Board.shuffle(4)
    assert length(tiles) == 16
    assert Enum.sort(tiles) == Enum.to_list(0..15)
    assert Board.solvable?(tiles, 4)
  end

  test "produces an unsolved board" do
    tiles = Board.shuffle(4)
    refute Board.solved?(tiles, 4)
  end

  test "works for 3x3" do
    tiles = Board.shuffle(3, 100)
    assert length(tiles) == 9
    assert Enum.sort(tiles) == Enum.to_list(0..8)
  end
end
