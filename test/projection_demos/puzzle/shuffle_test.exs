defmodule ProjectionDemos.Puzzle.ShuffleTest do
  use ExUnit.Case, async: true

  alias ProjectionDemos.Puzzle.{Board, Shuffle}

  test "produces a board with all tiles present" do
    tiles = Shuffle.shuffle(5)
    assert length(tiles) == 25
    assert Enum.sort(tiles) == Enum.to_list(0..24)
  end

  test "produces an unsolved board" do
    # With 400+ random moves it's astronomically unlikely to return to solved
    tiles = Shuffle.shuffle(5)
    refute Board.solved?(tiles, 5)
  end

  test "works for 3x3" do
    tiles = Shuffle.shuffle(3, 100)
    assert length(tiles) == 9
    assert Enum.sort(tiles) == Enum.to_list(0..8)
  end
end
