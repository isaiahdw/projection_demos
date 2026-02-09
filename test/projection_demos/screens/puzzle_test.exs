defmodule ProjectionDemos.Screens.PuzzleTest do
  use ExUnit.Case

  alias ProjectionDemos.Screens.Puzzle
  alias ProjectionDemos.Puzzle.Board
  alias ProjectionUI.State

  setup do
    state = State.new(Puzzle.schema())
    {:ok, state: state}
  end

  test "mount starts with a shuffled running board", %{state: state} do
    {:ok, state} = Puzzle.mount(%{}, %{}, state)
    refute state.assigns[:tiles] == Board.solved(4)
    assert state.assigns[:moves] == 0
    assert state.assigns[:running] == true
    assert state.assigns[:won] == false
  end

  test "shuffle starts game", %{state: state} do
    {:noreply, state} = Puzzle.handle_event("puzzle.shuffle", %{}, state)

    assert state.assigns[:running] == true
    assert state.assigns[:won] == false
    assert state.assigns[:moves] == 0
    refute Board.solved?(state.assigns[:tiles], 4)
  end

  test "reset returns to solved", %{state: state} do
    {:noreply, state} = Puzzle.handle_event("puzzle.shuffle", %{}, state)
    {:noreply, state} = Puzzle.handle_event("puzzle.reset", %{}, state)

    assert state.assigns[:tiles] == Board.solved(4)
    assert state.assigns[:running] == false
    assert state.assigns[:moves] == 0
  end

  test "tap moves tile when running", %{state: state} do
    {:noreply, state} = Puzzle.handle_event("puzzle.shuffle", %{}, state)
    blank = Board.blank_index(state.assigns[:tiles])
    neighbor = Board.neighbors(blank, 4) |> List.first()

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
    assert state.assigns[:running] == false
    assert state.assigns[:status_text] == "Paused"
    assert state.assigns[:solver_status] == "Solver: paused"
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
    invalid_tiles = Enum.to_list(1..16)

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
    invalid_tiles = Enum.to_list(1..16)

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
    solved = Board.solved(4)
    one_move_away = Board.swap(solved, 15, 14)
    two_moves_away = Board.swap(one_move_away, 14, 10)

    state =
      state
      |> State.assign(:tiles, two_moves_away)
      |> State.assign(:running, true)
      |> State.assign(:won, false)

    {:noreply, state} = Puzzle.handle_event("puzzle.solve", %{}, state)
    assert state.assigns[:auto_solving] == true
    assert String.starts_with?(state.assigns[:status_text], "Solving...")

    state =
      Enum.reduce_while(1..20, state, fn _i, acc ->
        if acc.assigns[:tiles] == solved do
          {:halt, acc}
        else
          {:noreply, next_state} = Puzzle.handle_event("puzzle.solve_step", %{}, acc)
          {:cont, next_state}
        end
      end)

    assert state.assigns[:tiles] == solved
    assert state.assigns[:auto_solving] == false
    assert state.assigns[:won] == true
    assert state.assigns[:running] == false
    assert state.assigns[:status_text] =~ "Solved in "
    assert hd(state.assigns[:high_scores]) =~ "Engine"
    assert hd(state.assigns[:high_scores]) =~ "Engine ("
    assert hd(state.assigns[:high_scores]) =~ "#{state.assigns[:moves]} "
    assert hd(state.assigns[:high_scores]) =~ " in "
  end

  test "records high score when user solves", %{state: state} do
    solved = Board.solved(4)
    one_move_away = Board.swap(solved, 15, 14)

    state =
      state
      |> State.assign(:tiles, one_move_away)
      |> State.assign(:running, true)
      |> State.assign(:won, false)
      |> State.assign(:moves, 0)

    {:noreply, state} = Puzzle.handle_event("puzzle.tap", %{"arg" => "15"}, state)

    assert state.assigns[:won] == true
    assert state.assigns[:status_text] == "You win in 1 move!"
    assert state.assigns[:high_scores] == ["1. Gold - 1 move in 0s - User"]
  end

  test "high scores keep last 10 games ordered by fewest moves", %{state: state} do
    solved = Board.solved(4)
    one_move_away = Board.swap(solved, 15, 14)

    state =
      Enum.reduce(1..12, state, fn i, acc ->
        final_moves = rem(i, 5) + 1

        round_state =
          acc
          |> State.assign(:tiles, one_move_away)
          |> State.assign(:running, true)
          |> State.assign(:won, false)
          |> State.assign(:moves, final_moves - 1)
          |> State.assign(:seconds, rem(i, 7))

        {:noreply, next_state} = Puzzle.handle_event("puzzle.tap", %{"arg" => "15"}, round_state)
        next_state
      end)

    assert length(state.assigns[:high_scores]) == 10
    assert hd(state.assigns[:high_scores]) =~ "1. Gold -"
    assert hd(state.assigns[:high_scores]) =~ "1 move in "
    assert Enum.at(state.assigns[:high_scores], 1) =~ "2. Silver -"
    assert Enum.at(state.assigns[:high_scores], 2) =~ "3. Bronze -"
    assert List.last(state.assigns[:high_scores]) =~ "5 moves in "
  end

  test "high scores break move ties by quickest time", %{state: state} do
    solved = Board.solved(4)
    one_move_away = Board.swap(solved, 15, 14)

    slower =
      state
      |> State.assign(:tiles, one_move_away)
      |> State.assign(:running, true)
      |> State.assign(:won, false)
      |> State.assign(:moves, 0)
      |> State.assign(:seconds, 8)

    {:noreply, state} = Puzzle.handle_event("puzzle.tap", %{"arg" => "15"}, slower)

    faster =
      state
      |> State.assign(:tiles, one_move_away)
      |> State.assign(:running, true)
      |> State.assign(:won, false)
      |> State.assign(:moves, 0)
      |> State.assign(:seconds, 3)

    {:noreply, state} = Puzzle.handle_event("puzzle.tap", %{"arg" => "15"}, faster)

    assert hd(state.assigns[:high_scores]) =~ "1 move in 3s"
    assert Enum.at(state.assigns[:high_scores], 1) =~ "1 move in 8s"
  end

  test "solve_step is ignored when not auto_solving", %{state: state} do
    {:noreply, new_state} = Puzzle.handle_event("puzzle.solve_step", %{}, state)
    assert new_state.assigns == state.assigns
  end

  test "set_speed updates step_ms", %{state: state} do
    {:noreply, state} = Puzzle.handle_event("puzzle.set_speed", %{"arg" => "50"}, state)
    assert state.assigns[:step_ms] == 50
  end

  test "set_solver updates solver mode", %{state: state} do
    {:noreply, state} = Puzzle.handle_event("puzzle.set_solver", %{"arg" => "teacher"}, state)
    assert state.assigns[:solver_mode] == "teacher"
    assert state.assigns[:auto_solving] == false
    assert state.assigns[:status_text] == "Solver mode: Teacher"
  end

  test "set_solver supports simple backend mode", %{state: state} do
    {:noreply, state} = Puzzle.handle_event("puzzle.set_solver", %{"arg" => "slide16"}, state)
    assert state.assigns[:solver_mode] == "slide16"
    assert state.assigns[:status_text] == "Solver mode: Simple"
  end

  test "router includes puzzle route" do
    assert "puzzle" in ProjectionDemos.Router.route_names()
  end

end
