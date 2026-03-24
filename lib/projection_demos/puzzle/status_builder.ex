defmodule ProjectionDemos.Puzzle.StatusBuilder do
  @moduledoc """
  Builds status payloads returned by the solver after each step.
  """

  @doc """
  Builds solver status from context and options.

  Options:
  - `:plan_state` — `:executing | :stuck | :planning`
  - `:notes` — list of strings
  - `:backend` — `:slide16`
  - `:backend_meta` — map of backend-specific info
  - `:intent` — override intent map
  """
  def build(ctx, _tiles_before, _tiles_after, opts) do
    plan_state = Keyword.get(opts, :plan_state, :executing)
    notes = Keyword.get(opts, :notes, [])
    backend = Keyword.get(opts, :backend, :auto)
    backend_meta = Keyword.get(opts, :backend_meta, %{})
    intent = build_intent(Keyword.get(opts, :intent, ctx.intent), ctx.phase)

    %{
      phase: ctx.phase,
      intent: intent,
      plan: %{
        state: plan_state,
        remaining_moves: remaining_moves(ctx.phase, plan_state, backend_meta)
      },
      backend: %{name: backend, meta: backend_meta},
      progress: %{moves_made: max(Map.get(ctx, :steps, 0), 0)},
      notes: notes |> Enum.filter(&is_binary/1) |> Enum.take(-5)
    }
  end

  def build_intent(nil, :done),
    do: %{kind: :done, description: "Puzzle solved"}

  def build_intent(nil, _phase),
    do: %{kind: :solve, description: "Selecting next move"}

  def build_intent(intent, _phase), do: intent

  defp remaining_moves(:done, _plan_state, _backend_meta), do: 0

  defp remaining_moves(_phase, :executing, %{depth_found: depth})
       when is_integer(depth) and depth >= 0,
       do: depth

  defp remaining_moves(_phase, _plan_state, _backend_meta), do: 0
end
