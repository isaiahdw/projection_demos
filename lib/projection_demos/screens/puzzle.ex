defmodule ProjectionDemos.Screens.Puzzle do
  @moduledoc """
  Sliding puzzle screen — a thin coordinator demonstrating Projection's lifecycle.

  Display concerns are delegated to live components:

    - `PuzzleBoard`   — tile display, derives labels/crops from raw tile data
    - `PuzzleSidebar` — status text, scores, hint display

  Game logic lives in domain modules:

    - `Board`      — grid operations, shuffling, hint computation
    - `AutoSolver` — solver task dispatch, timing, status formatting
  """
  use ProjectionUI, :screen
  require Logger

  alias ProjectionDemos.Puzzle.AutoSolver
  alias ProjectionDemos.Puzzle.Board
  alias ProjectionDemos.Components.ActionButton, as: ActionButtonComponent
  alias ProjectionDemos.Components.TileCell, as: TileCellComponent
  alias ProjectionDemos.Components.PuzzleBoard, as: PuzzleBoardComponent
  alias ProjectionDemos.Components.PuzzleSidebar, as: PuzzleSidebarComponent

  @size 4

  # ---------------------------------------------------------------------------
  # Schema
  # ---------------------------------------------------------------------------

  schema do
    component(:action_button, ActionButtonComponent)
    component(:tile_cell, TileCellComponent)
    component(:board, PuzzleBoardComponent)
    component(:sidebar, PuzzleSidebarComponent)

    field(:moves, :integer, default: 0)
    field(:seconds, :integer, default: 0)
    field(:running, :bool, default: false)
    field(:won, :bool, default: false)
    field(:auto_solving, :bool, default: false)
  end

  # ---------------------------------------------------------------------------
  # Lifecycle: mount/3
  # ---------------------------------------------------------------------------

  @impl true
  def mount(_params, _session, state) do
    {:ok, new_game(state)}
  end

  # ---------------------------------------------------------------------------
  # Lifecycle: handle_event/3
  # ---------------------------------------------------------------------------

  @impl true
  def handle_event("puzzle.shuffle", _params, state) do
    {:noreply, new_game(state)}
  end

  def handle_event("puzzle.reset", _params, state) do
    {:noreply, reset_board(state, Board.solved(@size), running: false, won: true)}
  end

  def handle_event("puzzle.tap", %{"arg" => arg}, state) do
    with {index, _} <- Integer.parse(arg),
         true <- state.assigns[:running] and not state.assigns[:auto_solving],
         {:ok, new_tiles} <- Board.tap(tiles(state), index, @size) do
      state =
        state
        |> set_tiles(new_tiles)
        |> update(:moves, &(&1 + 1))
        |> assign(:solver_ctx, AutoSolver.new_ctx())
        |> clear_hint()
        |> check_win(new_tiles)

      {:noreply, state}
    else
      _ -> {:noreply, state}
    end
  end

  def handle_event("puzzle.solve", _params, state) do
    if Board.solved?(tiles(state), @size) or state.assigns[:auto_solving] do
      {:noreply, state}
    else
      Logger.info("puzzle.solve size=#{@size}")

      state =
        state
        |> assign(:auto_solving, true)
        |> assign(:solver_ctx, AutoSolver.new_ctx())
        |> assign(:running, true)
        |> assign(:last_second_tick_ms, AutoSolver.clock_ms())
        |> assign(:last_auto_step_ms, AutoSolver.initial_step_ms())
        |> push_sidebar(status_text: "Solving...", solver_status: "Solver: planning")
        |> clear_hint()
        |> maybe_dispatch_solver()

      {:noreply, state}
    end
  end

  def handle_event("puzzle.solve_step", _params, state) do
    if state.assigns[:auto_solving],
      do: {:noreply, maybe_dispatch_solver(state)},
      else: {:noreply, state}
  end

  def handle_event("puzzle.stop", _params, state) do
    {:noreply,
     state
     |> stop_auto_solve()
     |> assign(:running, false)
     |> push_sidebar(status_text: "Paused", solver_status: "Solver: paused", hint_text: "")
     |> clear_hint()}
  end

  def handle_event("puzzle.hint", _params, state) do
    game_tiles = tiles(state)

    if Board.solved?(game_tiles, @size) do
      {:noreply, state |> clear_hint() |> push_sidebar(hint_text: "Already solved!")}
    else
      case Board.hint(game_tiles, @size) do
        {:ok, tile_pos, tile_id} ->
          {:noreply,
           state
           |> push_board(hint_from: tile_pos, hint_to: 99)
           |> push_sidebar(hint_text: "Slide tile #{tile_id}")}

        :error ->
          {:noreply, state |> clear_hint() |> push_sidebar(hint_text: "No hint available")}
      end
    end
  end

  def handle_event(_event, _params, state), do: {:noreply, state}

  # ---------------------------------------------------------------------------
  # Lifecycle: handle_info/2
  # ---------------------------------------------------------------------------

  @impl true
  def handle_info(:tick, state) do
    {:noreply, state |> tick_timer() |> tick_auto_step()}
  end

  def handle_info({ref, {task_token, task_tiles, result}}, state) when is_reference(ref) do
    Process.demonitor(ref, [:flush])

    if task_token != state.assigns[:solver_task_token] or tiles(state) != task_tiles do
      {:noreply, assign(state, :solver_task_pending, false)}
    else
      state = assign(state, :solver_task_pending, false)

      case AutoSolver.apply_result(task_tiles, result) do
        {:moved, new_tiles, next_ctx, status} ->
          {:noreply, apply_solver_move(state, new_tiles, next_ctx, status)}

        {:done, status} ->
          {:noreply,
           state
           |> stop_auto_solve()
           |> assign(:running, true)
           |> push_sidebar(status_text: "Done", solver_status: AutoSolver.status_line(status))}

        {:error, reason, status} ->
          {:noreply,
           state
           |> stop_auto_solve()
           |> assign(:running, true)
           |> push_sidebar(
             status_text: AutoSolver.error_text(reason),
             solver_status: AutoSolver.status_line(status)
           )}

        :interrupted ->
          {:noreply, state |> stop_auto_solve() |> push_sidebar(status_text: "Solve interrupted")}
      end
    end
  end

  def handle_info({:DOWN, _ref, :process, _pid, _reason}, state) do
    {:noreply, assign(state, :solver_task_pending, false)}
  end

  def handle_info(_msg, state), do: {:noreply, state}

  # ---------------------------------------------------------------------------
  # Game helpers
  # ---------------------------------------------------------------------------

  defp new_game(state) do
    reset_board(state, Board.shuffle(@size), running: true, won: false)
  end

  defp reset_board(state, game_tiles, opts) do
    state
    |> set_tiles(game_tiles)
    |> assign(:moves, 0)
    |> assign(:seconds, 0)
    |> assign(:running, opts[:running])
    |> assign(:won, opts[:won])
    |> stop_auto_solve()
    |> push_sidebar(status_text: "", solver_status: "Solver: idle", hint_text: "")
    |> clear_hint()
    |> assign(:last_second_tick_ms, AutoSolver.clock_ms())
  end

  defp tiles(state), do: state.assigns[:game_tiles] |> List.wrap()

  defp set_tiles(state, new_tiles) do
    state
    |> assign(:game_tiles, new_tiles)
    |> push_board(tiles: new_tiles)
  end

  defp clear_hint(state), do: push_board(state, hint_from: 99, hint_to: 99)

  defp check_win(state, game_tiles) do
    if Board.solved?(game_tiles, @size) do
      moves = state.assigns[:moves]

      state
      |> assign(:won, true)
      |> assign(:running, false)
      |> push_sidebar(
        status_text: "You win in #{moves} #{move_word(moves)}!",
        record_game: [solved_by: :user, moves: moves, seconds: state.assigns[:seconds]]
      )
    else
      state
    end
  end

  # ---------------------------------------------------------------------------
  # Auto-solve
  # ---------------------------------------------------------------------------

  defp maybe_dispatch_solver(state) do
    if not state.assigns[:auto_solving] or state.assigns[:solver_task_pending] do
      state
    else
      game_tiles = tiles(state)
      ctx = state.assigns[:solver_ctx] || AutoSolver.new_ctx()
      task_token = (state.assigns[:solver_task_token] || 0) + 1

      AutoSolver.dispatch(game_tiles, ctx, task_token)

      state
      |> assign(:solver_task_pending, true)
      |> assign(:solver_task_token, task_token)
      |> assign(:last_auto_step_ms, AutoSolver.clock_ms())
    end
  end

  defp apply_solver_move(state, new_tiles, next_ctx, status) do
    state =
      state |> set_tiles(new_tiles) |> update(:moves, &(&1 + 1)) |> assign(:solver_ctx, next_ctx)

    if Board.solved?(new_tiles, @size) do
      moves = state.assigns[:moves]
      backend = get_in(status, [:backend, :name]) || :slide16

      state
      |> stop_auto_solve()
      |> assign(:won, true)
      |> assign(:running, false)
      |> push_sidebar(
        status_text: "Solved in #{moves} #{move_word(moves)}!",
        solver_status: AutoSolver.status_line(status),
        record_game: [
          solved_by: {:engine, backend},
          moves: moves,
          seconds: state.assigns[:seconds]
        ]
      )
    else
      state
      |> push_sidebar(
        status_text: AutoSolver.status_description(status),
        solver_status: AutoSolver.status_line(status)
      )
    end
  end

  defp stop_auto_solve(state) do
    state
    |> assign(:auto_solving, false)
    |> assign(:solver_ctx, AutoSolver.new_ctx())
    |> assign(:solver_task_pending, false)
    |> update(:solver_task_token, &((&1 || 0) + 1))
    |> assign(:last_auto_step_ms, -1)
  end

  defp tick_timer(state) do
    if state.assigns[:running] and not state.assigns[:won] do
      now = AutoSolver.clock_ms()
      last = state.assigns[:last_second_tick_ms] || now

      if now - last >= 1000,
        do: state |> assign(:last_second_tick_ms, now) |> update(:seconds, &(&1 + 1)),
        else: state
    else
      state
    end
  end

  defp tick_auto_step(state) do
    if state.assigns[:auto_solving] and
         AutoSolver.step_due?(state.assigns[:last_auto_step_ms] || -1),
       do: maybe_dispatch_solver(state),
       else: state
  end

  # ---------------------------------------------------------------------------
  # Component helpers
  # ---------------------------------------------------------------------------

  defp push_board(state, updates) do
    current = state.assigns[:board] || %{}
    assign(state, :board, Map.merge(current, Map.new(updates)))
  end

  defp push_sidebar(state, updates) do
    current = state.assigns[:sidebar] || %{}
    assign(state, :sidebar, Map.merge(current, Map.new(updates)))
  end

  defp move_word(1), do: "move"
  defp move_word(_), do: "moves"
end
