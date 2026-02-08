defmodule ProjectionDemos.Puzzle.SolverTest do
  use ExUnit.Case, async: true

  alias ProjectionDemos.Puzzle.{Board, Shuffle, Solver}

  test "already solved returns empty plan" do
    assert {:ok, []} = Solver.plan(Board.solved(5), 5)
  end

  test "solves a board one move from solved" do
    solved = Board.solved(5)
    # Swap blank (pos 24) with its neighbor (pos 23)
    tiles = Board.swap(solved, 24, 23)

    assert {:ok, moves} = Solver.plan(tiles, 5)
    assert length(moves) >= 1

    result = apply_moves(tiles, moves)
    assert Board.solved?(result, 5)
  end

  test "solves a board two moves from solved" do
    solved = Board.solved(5)
    tiles = solved |> Board.swap(24, 23) |> Board.swap(23, 18)

    assert {:ok, moves} = Solver.plan(tiles, 5)
    result = apply_moves(tiles, moves)
    assert Board.solved?(result, 5)
  end

  test "solves shuffled 5x5 boards" do
    seed_rng(5_051)

    for _ <- 1..10 do
      tiles = Shuffle.shuffle(5)
      assert {:ok, moves} = Solver.plan(tiles, 5)
      result = apply_moves(tiles, moves)
      assert Board.solved?(result, 5), "Failed to solve: #{inspect(tiles)}"
    end
  end

  test "solves shuffled 3x3 boards" do
    seed_rng(3_031)

    for _ <- 1..20 do
      tiles = Shuffle.shuffle(3, 100)
      assert {:ok, moves} = Solver.plan(tiles, 3)
      result = apply_moves(tiles, moves)
      assert Board.solved?(result, 3), "Failed to solve 3x3: #{inspect(tiles)}"
    end
  end

  test "all moves involve the blank" do
    tiles = Shuffle.shuffle(5)
    {:ok, moves} = Solver.plan(tiles, 5)

    Enum.reduce(moves, tiles, fn {a, b}, current ->
      blank = Board.blank_index(current)
      assert a == blank or b == blank, "Move {#{a}, #{b}} doesn't involve blank at #{blank}"
      Board.swap(current, a, b)
    end)
  end

  test "solves known failing 3x3 regression boards" do
    boards = [
      [7, 2, 1, 4, 0, 5, 8, 6, 3],
      [5, 6, 7, 2, 0, 3, 4, 8, 1]
    ]

    Enum.each(boards, fn tiles ->
      assert {:ok, moves} = Solver.plan(tiles, 3)
      result = apply_moves(tiles, moves)
      assert Board.solved?(result, 3), "Failed 3x3 regression board: #{inspect(tiles)}"
    end)
  end

  test "solves known failing 5x5 regression boards" do
    boards = [
      [11, 1, 0, 15, 19, 23, 8, 6, 16, 14, 21, 22, 13, 9, 18, 7, 24, 5, 3, 4, 20, 10, 17, 12, 2],
      [21, 15, 0, 12, 6, 8, 13, 4, 14, 11, 7, 24, 20, 2, 10, 1, 17, 16, 3, 23, 19, 22, 18, 9, 5]
    ]

    Enum.each(boards, fn tiles ->
      assert {:ok, moves} = Solver.plan(tiles, 5)
      result = apply_moves(tiles, moves)
      assert Board.solved?(result, 5), "Failed 5x5 regression board: #{inspect(tiles)}"
    end)
  end

  test "returns error for unsolvable board parity" do
    unsolvable_3x3 = [2, 1, 3, 4, 5, 6, 7, 8, 0]
    assert {:error, _reason} = Solver.plan(unsolvable_3x3, 3)
  end

  defp apply_moves(tiles, moves) do
    Enum.reduce(moves, tiles, fn {a, b}, t -> Board.swap(t, a, b) end)
  end

  defp seed_rng(seed) do
    :rand.seed(:exsss, {seed, seed + 1, seed + 2})
  end
end
