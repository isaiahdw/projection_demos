defmodule ProjectionDemos.Screens.PuzzleTest do
  use ExUnit.Case

  alias ProjectionDemos.Screens.Puzzle
  alias ProjectionDemos.Puzzle.Board
  alias ProjectionDemos.Components.PuzzleSidebar, as: SidebarComponent
  alias ProjectionUI.State

  setup do
    state = State.new(Puzzle.schema())
    # Track sidebar component state to simulate live component updates in tests
    sidebar_state = State.new(SidebarComponent.schema())
    {:ok, state: state, sidebar: sidebar_state}
  end

  test "mount starts with a shuffled running board", %{state: state} do
    {:ok, state} = Puzzle.mount(%{}, %{}, state)
    refute state.assigns[:game_tiles] == Board.solved(4)
    assert state.assigns[:moves] == 0
    assert state.assigns[:running] == true
    assert state.assigns[:won] == false
  end

  test "shuffle starts game", %{state: state} do
    {:noreply, state} = Puzzle.handle_event("puzzle.shuffle", %{}, state)

    assert state.assigns[:running] == true
    assert state.assigns[:won] == false
    assert state.assigns[:moves] == 0
    refute Board.solved?(state.assigns[:game_tiles], 4)
  end

  test "reset returns to solved", %{state: state} do
    {:noreply, state} = Puzzle.handle_event("puzzle.shuffle", %{}, state)
    {:noreply, state} = Puzzle.handle_event("puzzle.reset", %{}, state)

    assert state.assigns[:game_tiles] == Board.solved(4)
    assert state.assigns[:running] == false
    assert state.assigns[:moves] == 0
  end

  test "tap moves tile when running", %{state: state} do
    {:noreply, state} = Puzzle.handle_event("puzzle.shuffle", %{}, state)
    blank = Board.blank_index(state.assigns[:game_tiles])
    neighbor = Board.neighbors(blank, 4) |> List.first()

    {:noreply, new_state} =
      Puzzle.handle_event("puzzle.tap", %{"arg" => to_string(neighbor)}, state)

    assert new_state.assigns[:moves] == 1
    assert new_state.assigns[:game_tiles] != state.assigns[:game_tiles]
  end

  test "tap ignored when not running", %{state: state} do
    {:noreply, new_state} =
      Puzzle.handle_event("puzzle.tap", %{"arg" => "23"}, state)

    assert new_state.assigns[:moves] == 0
  end

  test "hint provides move info", %{state: state} do
    {:noreply, state} = Puzzle.handle_event("puzzle.shuffle", %{}, state)
    {:noreply, state} = Puzzle.handle_event("puzzle.hint", %{}, state)

    assert sidebar(state, :hint_text) != ""
    assert board(state, :hint_from) != 99
    assert board(state, :hint_to) == 99
  end

  test "stop clears hint markers and text", %{state: state} do
    {:noreply, state} = Puzzle.handle_event("puzzle.shuffle", %{}, state)
    {:noreply, state} = Puzzle.handle_event("puzzle.hint", %{}, state)
    assert sidebar(state, :hint_text) != ""
    assert board(state, :hint_from) != 99

    {:noreply, state} = Puzzle.handle_event("puzzle.stop", %{}, state)

    assert state.assigns[:auto_solving] == false
    assert state.assigns[:running] == false
    assert sidebar(state, :status_text) == "Paused"
    assert sidebar(state, :solver_status) == "Solver: paused"
    assert sidebar(state, :hint_text) == ""
    assert board(state, :hint_from) == 99
    assert board(state, :hint_to) == 99
  end

  test "hint on solved board clears stale hint markers", %{state: state} do
    state =
      state
      |> State.assign(:game_tiles, Board.solved(4))
      |> State.assign(:board, %{hint_from: 1, hint_to: 2})

    {:noreply, state} = Puzzle.handle_event("puzzle.hint", %{}, state)

    assert sidebar(state, :hint_text) == "Already solved!"
    assert board(state, :hint_from) == 99
    assert board(state, :hint_to) == 99
  end

  test "hint solver error clears stale hint markers", %{state: state} do
    state =
      state
      |> State.assign(:game_tiles, Enum.to_list(1..16))
      |> State.assign(:board, %{hint_from: 3, hint_to: 4})

    {:noreply, state} = Puzzle.handle_event("puzzle.hint", %{}, state)

    assert sidebar(state, :hint_text) == "No hint available"
    assert board(state, :hint_from) == 99
    assert board(state, :hint_to) == 99
  end

  test "solve solver error clears hint markers", %{state: state} do
    state =
      state
      |> State.assign(:game_tiles, Enum.to_list(1..16))
      |> State.assign(:board, %{hint_from: 7, hint_to: 8})

    {:noreply, state} = Puzzle.handle_event("puzzle.solve", %{}, state)
    state = flush_solver_task(state)

    assert sidebar(state, :status_text) == "No solution found"
    assert board(state, :hint_from) == 99
    assert board(state, :hint_to) == 99
  end

  test "solve_step progresses auto-solve and finishes solved", %{state: state, sidebar: sidebar} do
    solved = Board.solved(4)
    two_moves_away = solved |> Board.swap(15, 14) |> Board.swap(14, 10)

    state =
      state
      |> State.assign(:game_tiles, two_moves_away)
      |> State.assign(:board, %{tiles: two_moves_away})
      |> State.assign(:running, true)
      |> State.assign(:won, false)

    {:noreply, state} = Puzzle.handle_event("puzzle.solve", %{}, state)
    state = flush_solver_task(state)
    assert state.assigns[:auto_solving] == true

    state =
      Enum.reduce_while(1..20, state, fn _i, acc ->
        if acc.assigns[:game_tiles] == solved do
          {:halt, acc}
        else
          {:noreply, next} = Puzzle.handle_event("puzzle.solve_step", %{}, acc)
          {:cont, flush_solver_task(next)}
        end
      end)

    assert state.assigns[:game_tiles] == solved
    assert state.assigns[:won] == true

    # Simulate sidebar component processing the record_game event
    sidebar = apply_sidebar_updates(sidebar, state)
    assert hd(sidebar.assigns[:high_scores]) =~ "Engine"
  end

  test "records high score when user solves", %{state: state, sidebar: sidebar} do
    one_move_away = Board.solved(4) |> Board.swap(15, 14)

    state =
      state
      |> State.assign(:game_tiles, one_move_away)
      |> State.assign(:board, %{tiles: one_move_away})
      |> State.assign(:running, true)
      |> State.assign(:won, false)
      |> State.assign(:moves, 0)

    {:noreply, state} = Puzzle.handle_event("puzzle.tap", %{"arg" => "15"}, state)

    assert state.assigns[:won] == true
    assert sidebar(state, :status_text) == "You win in 1 move!"

    sidebar = apply_sidebar_updates(sidebar, state)
    assert sidebar.assigns[:high_scores] == ["1. Gold - 1 move in 0s - User"]
  end

  test "high scores keep last 10 games ordered by fewest moves", %{state: state, sidebar: sidebar} do
    one_move_away = Board.solved(4) |> Board.swap(15, 14)

    {_state, sidebar} =
      Enum.reduce(1..12, {state, sidebar}, fn i, {acc, sb} ->
        round_state =
          acc
          |> State.assign(:game_tiles, one_move_away)
          |> State.assign(:board, %{tiles: one_move_away})
          |> State.assign(:running, true)
          |> State.assign(:won, false)
          |> State.assign(:moves, rem(i, 5))
          |> State.assign(:seconds, rem(i, 7))

        {:noreply, next} = Puzzle.handle_event("puzzle.tap", %{"arg" => "15"}, round_state)
        {next, apply_sidebar_updates(sb, next)}
      end)

    scores = sidebar.assigns[:high_scores]
    assert length(scores) == 10
    assert hd(scores) =~ "1. Gold -"
    assert hd(scores) =~ "1 move in "
  end

  test "high scores break move ties by quickest time", %{state: state, sidebar: sidebar} do
    one_move_away = Board.solved(4) |> Board.swap(15, 14)

    slower =
      state
      |> State.assign(:game_tiles, one_move_away)
      |> State.assign(:board, %{tiles: one_move_away})
      |> State.assign(:running, true)
      |> State.assign(:won, false)
      |> State.assign(:moves, 0)
      |> State.assign(:seconds, 8)

    {:noreply, state} = Puzzle.handle_event("puzzle.tap", %{"arg" => "15"}, slower)
    sidebar = apply_sidebar_updates(sidebar, state)

    faster =
      state
      |> State.assign(:game_tiles, one_move_away)
      |> State.assign(:board, %{tiles: one_move_away})
      |> State.assign(:running, true)
      |> State.assign(:won, false)
      |> State.assign(:moves, 0)
      |> State.assign(:seconds, 3)

    {:noreply, state} = Puzzle.handle_event("puzzle.tap", %{"arg" => "15"}, faster)
    sidebar = apply_sidebar_updates(sidebar, state)

    scores = sidebar.assigns[:high_scores]
    assert hd(scores) =~ "1 move in 3s"
    assert Enum.at(scores, 1) =~ "1 move in 8s"
  end

  test "solve_step is ignored when not auto_solving", %{state: state} do
    {:noreply, new_state} = Puzzle.handle_event("puzzle.solve_step", %{}, state)
    assert new_state.assigns == state.assigns
  end

  test "router includes puzzle route" do
    assert "puzzle" in ProjectionDemos.Router.route_names()
  end

  # --- Test helpers ---

  defp board(state, key), do: get_in(state.assigns, [:board, key])
  defp sidebar(state, key), do: get_in(state.assigns, [:sidebar, key])

  # Simulates the Session calling the sidebar component's update/2
  defp apply_sidebar_updates(sidebar_state, screen_state) do
    sidebar_assigns = screen_state.assigns[:sidebar] || %{}
    {:ok, sidebar_state} = SidebarComponent.update(sidebar_assigns, sidebar_state)
    sidebar_state
  end

  defp flush_solver_task(state) do
    receive do
      {ref, {_token, _tiles, _result} = payload} when is_reference(ref) ->
        {:noreply, state} = Puzzle.handle_info({ref, payload}, state)
        state
    after
      1000 -> state
    end
  end
end
