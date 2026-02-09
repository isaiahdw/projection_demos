defmodule ProjectionDemos.Puzzle.BoardTest do
  use ExUnit.Case, async: true

  alias ProjectionDemos.Puzzle.Board

  describe "solved/1" do
    test "returns correct 3x3 layout" do
      assert Board.solved(3) == [1, 2, 3, 4, 5, 6, 7, 8, 0]
    end

    test "returns correct 4x4 layout" do
      expected = Enum.to_list(1..15) ++ [0]
      assert Board.solved(4) == expected
    end
  end

  describe "solved?/2" do
    test "recognizes solved board" do
      assert Board.solved?(Board.solved(4), 4)
    end

    test "rejects unsolved board" do
      refute Board.solved?([0, 1, 2, 3, 4, 5, 6, 7, 8], 3)
    end
  end

  describe "blank_index/1" do
    test "finds blank in solved 4x4" do
      assert Board.blank_index(Board.solved(4)) == 15
    end

    test "finds blank at start" do
      assert Board.blank_index([0, 1, 2, 3, 4, 5, 6, 7, 8]) == 0
    end
  end

  describe "neighbors/2" do
    test "corner has 2 neighbors" do
      assert length(Board.neighbors(0, 4)) == 2
      assert Enum.sort(Board.neighbors(0, 4)) == [1, 4]
    end

    test "edge has 3 neighbors" do
      assert length(Board.neighbors(1, 4)) == 3
    end

    test "center has 4 neighbors" do
      assert length(Board.neighbors(5, 4)) == 4
      assert Enum.sort(Board.neighbors(5, 4)) == [1, 4, 6, 9]
    end
  end

  describe "adjacent?/3" do
    test "horizontally adjacent" do
      assert Board.adjacent?(0, 1, 4)
    end

    test "vertically adjacent" do
      assert Board.adjacent?(0, 4, 4)
    end

    test "not adjacent diagonally" do
      refute Board.adjacent?(0, 5, 4)
    end

    test "not adjacent across rows" do
      refute Board.adjacent?(3, 4, 4)
    end
  end

  describe "swap/3" do
    test "swaps two positions" do
      tiles = [1, 2, 3, 4, 5, 6, 7, 8, 0]
      assert Board.swap(tiles, 7, 8) == [1, 2, 3, 4, 5, 6, 7, 0, 8]
    end
  end

  describe "tap/3" do
    test "valid move slides tile into blank" do
      tiles = [1, 2, 3, 4, 5, 6, 7, 0, 8]
      assert {:ok, [1, 2, 3, 4, 5, 6, 0, 7, 8]} = Board.tap(tiles, 6, 3)
    end

    test "invalid move returns :invalid" do
      tiles = [1, 2, 3, 4, 5, 6, 7, 0, 8]
      assert :invalid = Board.tap(tiles, 0, 3)
    end
  end

end
