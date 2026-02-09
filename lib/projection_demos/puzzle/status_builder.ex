defmodule ProjectionDemos.Puzzle.StatusBuilder do
  @moduledoc """
  Deterministic status payload builder for puzzle solver steps.
  """

  @doc """
  Builds solver status.

  Options:
  - `:plan_state` (`:executing | :stuck | :planning | :replanning`)
  - `:notes` (list of strings)
  - `:backend` (`:teacher | :policy_cnn | :slide16 | :auto`)
  - `:backend_meta` (map)
  - `:intent` (override intent map)
  """
  def build(ctx, _tiles_before, _tiles_after, opts) do
    plan_state = Keyword.get(opts, :plan_state, :executing)
    notes = Keyword.get(opts, :notes, [])
    backend = Keyword.get(opts, :backend, :auto)
    backend_meta = Keyword.get(opts, :backend_meta, %{})
    intent = status_intent(Keyword.get(opts, :intent, ctx.intent), ctx.phase)
    remaining_moves = remaining_moves(ctx.phase, plan_state, backend_meta)

    %{
      phase: ctx.phase,
      intent: intent,
      plan: %{
        state: plan_state,
        remaining_moves: remaining_moves,
        remaining_known: remaining_known?(ctx.phase, plan_state, backend_meta),
        goal: goal_summary(intent),
        window: nil
      },
      backend: %{
        name: backend,
        meta: backend_meta
      },
      progress: %{
        moves_made: max(Map.get(ctx, :steps, 0), 0)
      },
      notes: trim_notes(notes)
    }
  end

  def trim_notes(notes) when is_list(notes),
    do: notes |> Enum.filter(&is_binary/1) |> Enum.take(-5)

  def status_intent(nil, :done) do
    %{
      kind: :done,
      tile_ids: [],
      target_positions: [],
      description: "Puzzle solved"
    }
  end

  def status_intent(nil, _phase) do
    %{
      kind: :solve,
      tile_ids: [],
      target_positions: [],
      description: "Selecting next move"
    }
  end

  def status_intent(intent, _phase), do: intent

  defp remaining_moves(:done, _plan_state, _backend_meta), do: 0

  defp remaining_moves(_phase, plan_state, backend_meta) when is_map(backend_meta) do
    case {plan_state, Map.get(backend_meta, :depth_found)} do
      {:executing, depth} when is_integer(depth) and depth >= 0 -> depth
      _ -> 0
    end
  end

  defp remaining_known?(:done, _plan_state, _backend_meta), do: true

  defp remaining_known?(_phase, plan_state, backend_meta) when is_map(backend_meta) do
    case {plan_state, Map.get(backend_meta, :depth_found)} do
      {:executing, depth} when is_integer(depth) and depth >= 0 -> true
      _ -> false
    end
  end

  defp goal_summary(intent) when is_map(intent) do
    %{
      kind: Map.get(intent, :kind),
      description: Map.get(intent, :description, ""),
      tile_ids: Map.get(intent, :tile_ids, []),
      target_positions: Map.get(intent, :target_positions, [])
    }
  end

  defp goal_summary(_), do: %{kind: nil, description: "", tile_ids: [], target_positions: []}
end
