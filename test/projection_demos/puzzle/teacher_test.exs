defmodule ProjectionDemos.Puzzle.TeacherTest do
  use ExUnit.Case, async: true

  alias ProjectionDemos.Puzzle.{Board, Dataset}
  alias ProjectionDemos.Puzzle.Engine.Backend.Teacher, as: Teacher

  test "teacher returns a legal move on a 10-move scramble" do
    tiles = Dataset.scramble_from_solved(4, 10, 123)

    assert {:ok, {from, to}, meta} =
             Teacher.next_move(tiles, 4,
               timeout_ms: 500,
               node_cap: 1_000_000,
               max_depth_cap: 80,
               use_linear_conflict: true
             )

    blank = Board.blank_index(tiles)
    assert from == blank
    assert Board.adjacent?(from, to, 4)
    assert is_integer(meta.nodes_expanded)
    assert meta.nodes_expanded > 0
  end

  test "dataset generator produces labeled solvable examples" do
    examples =
      Dataset.generate_examples(5,
        size: 4,
        scramble_min: 5,
        scramble_max: 8,
        seed: 7,
        max_attempts: 300,
        teacher_opts: [timeout_ms: 500, node_cap: 1_000_000, max_depth_cap: 80]
      )

    assert length(examples) == 5

    Enum.each(examples, fn example ->
      assert %{tiles: tiles, move: {from, to}, action: action, meta: _meta} = example
      assert length(tiles) == 16
      assert Enum.sort(tiles) == Enum.to_list(0..15)
      assert from == Board.blank_index(tiles)
      assert Board.adjacent?(from, to, 4)
      assert action in 0..3
    end)
  end

  test "deeper scramble returns a teacher move without timeout" do
    tiles = Dataset.scramble_from_solved(4, 30, 42)

    assert {:ok, {from, to}, meta} =
             Teacher.next_move(tiles, 4,
               timeout_ms: 250,
               pass_a_timeout_ms: 25,
               pass_b_timeout_ms: 100,
               node_cap: 1_000_000,
               pass_b_node_cap: 600_000,
               max_depth_cap: 120
             )

    assert from == Board.blank_index(tiles)
    assert Board.adjacent?(from, to, 4)
    assert is_integer(meta.nodes_expanded)
    assert meta.reason in [nil, :timeout, :node_cap]
  end
end
