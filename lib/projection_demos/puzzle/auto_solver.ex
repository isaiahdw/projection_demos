defmodule ProjectionDemos.Puzzle.AutoSolver do
  @moduledoc """
  Manages the auto-solve loop: dispatching solver tasks, applying results,
  timing auto-steps, and formatting solver status text.
  """
  require Logger

  alias ProjectionDemos.Puzzle.Board
  alias ProjectionDemos.Puzzle.Solver

  @size 4
  @step_interval_ms 140

  # --- Context ---

  def new_ctx, do: %{steps: 0, last_move: nil}

  # --- Task dispatch ---

  def dispatch(tiles, ctx, task_token) do
    Task.Supervisor.async_nolink(
      ProjectionDemos.PuzzleSolverTaskSupervisor,
      fn -> {task_token, tiles, run(tiles, ctx)} end
    )
  end

  defp run(tiles, ctx) do
    Solver.next_step(tiles, @size, Map.put(ctx, :backend, :slide16))
  rescue
    error ->
      Logger.error("puzzle.solve_step crashed: #{Exception.message(error)}")
      {:error, :solver_crash, ctx, crash_status(ctx, error)}
  catch
    kind, reason ->
      Logger.error("puzzle.solve_step crashed: #{inspect(kind)} #{inspect(reason)}")
      {:error, :solver_crash, ctx, crash_status(ctx, reason)}
  end

  def apply_result(tiles, result) do
    case result do
      {:ok, {from, to}, next_ctx, status} ->
        if Board.blank_index(tiles) in [from, to] and Board.adjacent?(from, to, @size) do
          {:moved, Board.swap(tiles, from, to), next_ctx, status}
        else
          :interrupted
        end

      {:done, _ctx, status} ->
        {:done, status}

      {:error, reason, _ctx, status} ->
        {:error, reason, status}
    end
  end

  # --- Timing ---

  def step_due?(last_auto_step_ms) do
    now = clock_ms()
    last = if last_auto_step_ms < 0, do: now - @step_interval_ms, else: last_auto_step_ms
    now - last >= @step_interval_ms
  end

  def initial_step_ms, do: clock_ms() - @step_interval_ms

  def clock_ms, do: System.monotonic_time(:millisecond)

  # --- Status formatting ---

  def status_line(status) do
    remaining = get_in(status, [:plan, :remaining_moves])
    suffix = if is_integer(remaining) and remaining > 0, do: " ~#{remaining} moves", else: ""
    "Solver: #{status.phase} / #{status.intent.kind} (#{status.plan.state})#{suffix}"
  end

  def status_description(status) do
    case status.intent.description do
      desc when is_binary(desc) and desc != "" -> "Solving... #{desc}"
      _ -> "Solving..."
    end
  end

  def error_text(:stuck), do: "Solver got stuck (try reshuffling)"
  def error_text(:unsolvable), do: "Board is unsolvable"
  def error_text(_), do: "No solution found"

  # --- Private ---

  defp crash_status(ctx, reason) do
    %{
      phase: Map.get(ctx, :phase, :solving),
      intent: %{kind: :solve, description: ""},
      plan: %{state: :stuck, remaining_moves: nil},
      notes: ["Solver crashed: #{inspect(reason)}"],
      backend: %{name: :slide16, meta: %{}}
    }
  end
end
