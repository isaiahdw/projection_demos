defmodule ProjectionDemos.Screens.PuzzleTest do
  use ExUnit.Case

  alias ProjectionDemos.Screens.Puzzle
  alias ProjectionDemos.Puzzle.Board
  alias ProjectionUI.State

  setup do
    state = State.new(Puzzle.schema())
    {:ok, state: state}
  end

  test "schema defaults to solved board", %{state: state} do
    assert state.assigns[:tiles] == Board.solved(5)
    assert state.assigns[:moves] == 0
    assert state.assigns[:running] == false
    assert state.assigns[:won] == false
  end

  test "shuffle starts game", %{state: state} do
    {:noreply, state} = Puzzle.handle_event("puzzle.shuffle", %{}, state)

    assert state.assigns[:running] == true
    assert state.assigns[:won] == false
    assert state.assigns[:moves] == 0
    refute Board.solved?(state.assigns[:tiles], 5)
  end

  test "reset returns to solved", %{state: state} do
    {:noreply, state} = Puzzle.handle_event("puzzle.shuffle", %{}, state)
    {:noreply, state} = Puzzle.handle_event("puzzle.reset", %{}, state)

    assert state.assigns[:tiles] == Board.solved(5)
    assert state.assigns[:running] == false
    assert state.assigns[:moves] == 0
  end

  test "tap moves tile when running", %{state: state} do
    {:noreply, state} = Puzzle.handle_event("puzzle.shuffle", %{}, state)
    blank = Board.blank_index(state.assigns[:tiles])
    neighbor = Board.neighbors(blank, 5) |> List.first()

    {:noreply, new_state} =
      Puzzle.handle_event("puzzle.tap", %{"arg" => to_string(neighbor)}, state)

    assert new_state.assigns[:moves] == 1
    assert new_state.assigns[:tiles] != state.assigns[:tiles]
  end

  test "tap ignored when not running", %{state: state} do
    {:noreply, new_state} =
      Puzzle.handle_event("puzzle.tap", %{"arg" => "23"}, state)

    assert new_state.assigns[:moves] == 0
  end

  test "hint provides move info", %{state: state} do
    {:noreply, state} = Puzzle.handle_event("puzzle.shuffle", %{}, state)
    {:noreply, state} = Puzzle.handle_event("puzzle.hint", %{}, state)

    assert state.assigns[:hint_text] != ""
    assert state.assigns[:hint_from] != 99
    assert state.assigns[:hint_to] != 99
  end

  test "stop clears hint markers and text", %{state: state} do
    {:noreply, state} = Puzzle.handle_event("puzzle.shuffle", %{}, state)
    {:noreply, state} = Puzzle.handle_event("puzzle.hint", %{}, state)
    assert state.assigns[:hint_text] != ""
    assert state.assigns[:hint_from] != 99
    assert state.assigns[:hint_to] != 99

    {:noreply, state} = Puzzle.handle_event("puzzle.stop", %{}, state)

    assert state.assigns[:auto_solving] == false
    assert state.assigns[:running] == true
    assert state.assigns[:status_text] == "Stopped. Keep playing!"
    assert state.assigns[:hint_text] == ""
    assert state.assigns[:hint_from] == 99
    assert state.assigns[:hint_to] == 99
  end

  test "hint on solved board clears stale hint markers", %{state: state} do
    state =
      state
      |> State.assign(:hint_text, "stale")
      |> State.assign(:hint_from, 1)
      |> State.assign(:hint_to, 2)

    {:noreply, state} = Puzzle.handle_event("puzzle.hint", %{}, state)

    assert state.assigns[:hint_text] == "Already solved!"
    assert state.assigns[:hint_from] == 99
    assert state.assigns[:hint_to] == 99
  end

  test "hint solver error clears stale hint markers", %{state: state} do
    invalid_tiles = Enum.to_list(1..25)

    state =
      state
      |> State.assign(:tiles, invalid_tiles)
      |> State.assign(:hint_text, "stale")
      |> State.assign(:hint_from, 3)
      |> State.assign(:hint_to, 4)

    {:noreply, state} = Puzzle.handle_event("puzzle.hint", %{}, state)

    assert state.assigns[:hint_text] == "No hint available"
    assert state.assigns[:hint_from] == 99
    assert state.assigns[:hint_to] == 99
  end

  test "solve solver error clears hint markers and text", %{state: state} do
    invalid_tiles = Enum.to_list(1..25)

    state =
      state
      |> State.assign(:tiles, invalid_tiles)
      |> State.assign(:hint_text, "stale")
      |> State.assign(:hint_from, 7)
      |> State.assign(:hint_to, 8)

    {:noreply, state} = Puzzle.handle_event("puzzle.solve", %{}, state)

    assert state.assigns[:status_text] == "No solution found"
    assert state.assigns[:hint_text] == ""
    assert state.assigns[:hint_from] == 99
    assert state.assigns[:hint_to] == 99
  end

  test "solve_step progresses auto-solve and finishes solved", %{state: state} do
    solved = Board.solved(5)
    one_move_away = Board.swap(solved, 24, 23)

    state =
      state
      |> State.assign(:tiles, one_move_away)
      |> State.assign(:running, true)
      |> State.assign(:won, false)

    {:noreply, state} = Puzzle.handle_event("puzzle.solve", %{}, state)
    assert state.assigns[:auto_solving] == true
    assert String.starts_with?(state.assigns[:status_text], "Solving...")

    {:noreply, state} = Puzzle.handle_event("puzzle.solve_step", %{}, state)

    assert state.assigns[:tiles] == solved
    assert state.assigns[:auto_solving] == false
    assert state.assigns[:won] == true
    assert state.assigns[:running] == false
    assert state.assigns[:status_text] == "Solved!"
  end

  test "solve_step is ignored when not auto_solving", %{state: state} do
    {:noreply, new_state} = Puzzle.handle_event("puzzle.solve_step", %{}, state)
    assert new_state.assigns == state.assigns
  end

  test "set_speed updates step_ms", %{state: state} do
    {:noreply, state} = Puzzle.handle_event("puzzle.set_speed", %{"arg" => "50"}, state)
    assert state.assigns[:step_ms] == 50
  end

  test "router includes puzzle route" do
    assert "puzzle" in ProjectionDemos.Router.route_names()
  end
end
