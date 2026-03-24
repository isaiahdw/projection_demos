defmodule ProjectionDemos.Components.PuzzleSidebar do
  @moduledoc """
  Live component for the puzzle sidebar — status display and score tracking.

  The parent screen pushes display updates and game completion events:

      push_sidebar(state, status_text: "Solving...")
      push_sidebar(state, record_game: [solved_by: :user, moves: 5, seconds: 12])

  The component handles scoring internally via `update/2`.
  """
  use ProjectionUI, :live_component

  alias ProjectionDemos.Puzzle.Scoring

  schema do
    field(:status_text, :string, default: "")
    field(:solver_status, :string, default: "Solver: idle")
    field(:hint_text, :string, default: "")
    field(:high_scores, :list, items: :string, default: [])
  end

  @impl true
  def update(assigns, state) do
    # Process record_game last — it computes high_scores, so we must not
    # overwrite it with a stale high_scores value from the same batch.
    {game_opts, display_assigns} = Map.pop(assigns, :record_game)

    state =
      Enum.reduce(display_assigns, state, fn
        {:status_text, v}, state -> assign(state, :status_text, v)
        {:solver_status, v}, state -> assign(state, :solver_status, v)
        {:hint_text, v}, state -> assign(state, :hint_text, v)
        {:high_scores, v}, state -> assign(state, :high_scores, v)
        _other, state -> state
      end)

    state = if game_opts, do: record_game(state, game_opts), else: state

    {:ok, state}
  end

  defp record_game(state, solved_by: solved_by, moves: moves, seconds: seconds) do
    recent = state.assigns[:recent_games_data] || []

    %{recent_games_data: data, high_scores: scores} =
      Scoring.record(recent, solved_by: solved_by, moves: moves, seconds: seconds)

    state
    |> assign(:recent_games_data, data)
    |> assign(:high_scores, scores)
  end
end
