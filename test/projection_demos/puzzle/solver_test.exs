defmodule ProjectionDemos.Puzzle.SolverTest do
  use ExUnit.Case, async: true

  alias ProjectionDemos.Puzzle.{Board, Solver}

  setup do
    Solver.clear_policy_cache()

    Application.put_env(:projection_demos, Solver,
      backend: :teacher,
      teacher_opts: [timeout_ms: 500, node_cap: 1_000_000, max_depth_cap: 80]
    )

    on_exit(fn ->
      Solver.clear_policy_cache()
      Application.delete_env(:projection_demos, Solver)
    end)

    :ok
  end

  test "next_step on solved board returns done" do
    tiles = Board.solved(4)

    assert {:done, next_ctx, status} = Solver.next_step(tiles, 4, %{})
    assert next_ctx.phase == :done
    assert status.phase == :done
    assert status.intent.kind == :done
  end

  test "next_step on simple scramble returns a legal move" do
    tiles = Board.solved(4) |> Board.swap(15, 14)

    assert {:ok, move, _next_ctx, status} = Solver.next_step(tiles, 4, %{})
    assert_legal_move(tiles, 4, move)
    assert status.phase in [:solving, :done]
    assert status.plan.state == :executing
  end

  test "missing policy returns policy_not_loaded" do
    Application.put_env(:projection_demos, Solver,
      backend: :policy_cnn,
      policy_cnn_path: "priv/does_not_exist_policy.params"
    )

    Solver.clear_policy_cache()

    tiles = Board.solved(4) |> Board.swap(15, 14)

    assert {:error, :policy_not_loaded, _ctx, status} = Solver.next_step(tiles, 4, %{})
    assert status.plan.state == :stuck
  end

  test "auto mode falls back to teacher when cnn is unavailable" do
    Application.put_env(:projection_demos, Solver,
      backend: :auto,
      policy_cnn_path: "priv/does_not_exist_policy.params",
      teacher_opts: [timeout_ms: 500, node_cap: 1_000_000, max_depth_cap: 80]
    )

    Solver.clear_policy_cache()
    tiles = Board.solved(4) |> Board.swap(15, 14)

    assert {:ok, move, _ctx, status} = Solver.next_step(tiles, 4, %{backend: :auto})
    assert_legal_move(tiles, 4, move)
    assert status.backend.name == :teacher
    assert is_map(status.backend.meta)
  end

  test "slide16 backend returns a legal move" do
    Application.put_env(:projection_demos, Solver, backend: :slide16)

    tiles = Board.solved(4) |> Board.swap(15, 14)

    assert {:ok, move, _ctx, status} = Solver.next_step(tiles, 4, %{backend: :slide16})
    assert_legal_move(tiles, 4, move)
    assert status.backend.name == :slide16
    assert is_map(status.backend.meta)
  end

  test "slide16 backend avoids immediate inverse of prior move" do
    Application.put_env(:projection_demos, Solver, backend: :slide16)

    tiles = Board.solved(4) |> Board.swap(15, 14)
    ctx = %{backend: :slide16, last_move: {15, 14}}

    assert {:ok, move, _ctx, status} = Solver.next_step(tiles, 4, ctx)
    refute move == {14, 15}
    assert status.backend.name == :slide16
  end

  test "slide16 backend solves a deterministic 4x4 scramble" do
    Application.put_env(:projection_demos, Solver, backend: :slide16)

    tiles = deterministic_scramble(4, 18)
    refute Board.solved?(tiles, 4)

    result =
      Enum.reduce_while(1..250, {tiles, %{backend: :slide16}}, fn _step, {current_tiles, ctx} ->
        case Solver.next_step(current_tiles, 4, ctx) do
          {:ok, move, next_ctx, _status} ->
            next_tiles = apply_move(current_tiles, move)

            if Board.solved?(next_tiles, 4) do
              {:halt, {:solved, next_tiles, next_ctx}}
            else
              {:cont, {next_tiles, next_ctx}}
            end

          {:done, next_ctx, _status} ->
            {:halt, {:solved, current_tiles, next_ctx}}

          {:error, reason, _next_ctx, _status} ->
            {:halt, {:error, reason, current_tiles}}
        end
      end)

    solved = Board.solved(4)

    assert match?({:solved, ^solved, _ctx}, result)
  end

  test "legacy ctx keys still allow a legal move" do
    tiles = Board.solved(2) |> Board.swap(3, 2)

    ctx = %{
      phase: :final,
      row: 0,
      col: 0,
      legacy_metric: List.duplicate(30, 15),
      steps: 0,
      backend: :teacher
    }

    assert {:ok, _move, _next_ctx, status} = Solver.next_step(tiles, 2, ctx)
    assert is_list(status.notes)
  end

  defp assert_legal_move(tiles, size, {from, to}) do
    blank = Board.blank_index(tiles)
    assert from == blank
    assert Board.adjacent?(from, to, size)
  end

  defp apply_move(tiles, {from, to}), do: Board.swap(tiles, from, to)

  defp deterministic_scramble(size, steps) do
    start = Board.solved(size)
    start_blank = Board.blank_index(start)

    {tiles, _blank, _prev_blank} =
      Enum.reduce(1..steps, {start, start_blank, nil}, fn _idx,
                                                          {current_tiles, blank, prev_blank} ->
        next_blank =
          blank
          |> Board.neighbors(size)
          |> Enum.reject(&(&1 == prev_blank))
          |> List.first()

        {Board.swap(current_tiles, blank, next_blank), next_blank, blank}
      end)

    tiles
  end
end
