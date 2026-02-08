defmodule ProjectionDemos.Puzzle.BoardTest do
  use ExUnit.Case, async: true

  alias ProjectionDemos.Puzzle.Board

  describe "solved/1" do
    test "returns correct 3x3 layout" do
      assert Board.solved(3) == [1, 2, 3, 4, 5, 6, 7, 8, 0]
    end

    test "returns correct 5x5 layout" do
      expected = Enum.to_list(1..24) ++ [0]
      assert Board.solved(5) == expected
    end
  end

  describe "solved?/2" do
    test "recognizes solved board" do
      assert Board.solved?(Board.solved(5), 5)
    end

    test "rejects unsolved board" do
      refute Board.solved?([0, 1, 2, 3, 4, 5, 6, 7, 8], 3)
    end
  end

  describe "blank_index/1" do
    test "finds blank in solved 5x5" do
      assert Board.blank_index(Board.solved(5)) == 24
    end

    test "finds blank at start" do
      assert Board.blank_index([0, 1, 2, 3, 4, 5, 6, 7, 8]) == 0
    end
  end

  describe "neighbors/2" do
    test "corner has 2 neighbors" do
      assert length(Board.neighbors(0, 5)) == 2
      assert Enum.sort(Board.neighbors(0, 5)) == [1, 5]
    end

    test "edge has 3 neighbors" do
      assert length(Board.neighbors(1, 5)) == 3
    end

    test "center has 4 neighbors" do
      assert length(Board.neighbors(12, 5)) == 4
      assert Enum.sort(Board.neighbors(12, 5)) == [7, 11, 13, 17]
    end
  end

  describe "adjacent?/3" do
    test "horizontally adjacent" do
      assert Board.adjacent?(0, 1, 5)
    end

    test "vertically adjacent" do
      assert Board.adjacent?(0, 5, 5)
    end

    test "not adjacent diagonally" do
      refute Board.adjacent?(0, 6, 5)
    end

    test "not adjacent across rows" do
      refute Board.adjacent?(4, 5, 5)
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

  describe "bfs_path/4" do
    test "returns empty for same position" do
      assert Board.bfs_path(0, 0, 5, MapSet.new()) == []
    end

    test "finds direct neighbor path" do
      path = Board.bfs_path(0, 1, 5, MapSet.new())
      assert path == [1]
    end

    test "finds path around obstacles" do
      # Block the direct horizontal path through position 1
      avoid = MapSet.new([1])
      path = Board.bfs_path(0, 2, 5, avoid)
      assert is_list(path)
      assert List.last(path) == 2
      refute 1 in path
    end

    test "returns nil when no path exists" do
      # Surround position 0 completely
      avoid = MapSet.new([1, 5])
      assert Board.bfs_path(0, 24, 5, avoid) == nil
    end
  end
end
