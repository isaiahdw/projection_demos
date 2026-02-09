defmodule ProjectionDemos.Puzzle.Solver do
  @moduledoc """
  Lightweight adapter for puzzle solving backends.

  `Solver` keeps the public API and delegates execution to
  `ProjectionDemos.Puzzle.Engine.Runtime`.
  """

  alias ProjectionDemos.Puzzle.Engine.Runtime

  @doc "Convenience wrapper around `next_step/3` with an empty context."
  @spec next_move(list(non_neg_integer()), pos_integer()) ::
          {:ok, {non_neg_integer(), non_neg_integer()}} | :done | {:error, term()}
  def next_move(tiles, size), do: Runtime.next_move(tiles, size)

  @doc "Returns configured backend label used by default."
  @spec strategy_label() :: String.t()
  def strategy_label, do: Runtime.strategy_label()

  @doc "Clears cached backend state (e.g. cached CNN params)."
  @spec clear_policy_cache() :: :ok
  def clear_policy_cache, do: Runtime.clear_policy_cache()

  @doc """
  Computes one solver move.

  Returns:
  - `{:ok, move, next_ctx, status}`
  - `{:done, next_ctx, status}`
  - `{:error, reason, next_ctx, status}`
  """
  @spec next_step(list(non_neg_integer()), pos_integer(), map()) ::
          {:ok, {non_neg_integer(), non_neg_integer()}, map(), map()}
          | {:done, map(), map()}
          | {:error, term(), map(), map()}
  def next_step(tiles, size, ctx \\ %{}), do: Runtime.next_step(tiles, size, ctx)
end
