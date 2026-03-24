defmodule ProjectionDemos.Puzzle.Engine.Runtime do
  @moduledoc """
  Runtime orchestrator for puzzle-solving backends.

  This module keeps lightweight step context and delegates move selection
  to the Slide16 backend engine.
  """

  alias ProjectionDemos.Puzzle.Board
  alias ProjectionDemos.Puzzle.Engine.Backend.Slide16, as: Slide16Backend
  alias ProjectionDemos.Puzzle.StatusBuilder
  require Logger

  @doc "Convenience wrapper around `next_step/3` with an empty context."
  def next_move(tiles, size) do
    case next_step(tiles, size, %{}) do
      {:ok, move, _next_ctx, _status} -> {:ok, move}
      {:done, _next_ctx, _status} -> :done
      {:error, reason, _next_ctx, _status} -> {:error, reason}
    end
  end

  @doc "Returns configured backend label used by default."
  def strategy_label, do: "slide16"

  @doc """
  Computes one solver move.

  Returns:
  - `{:ok, move, next_ctx, status}`
  - `{:done, next_ctx, status}`
  - `{:error, reason, next_ctx, status}`
  """
  def next_step(tiles, size, ctx \\ %{}) do
    ctx = normalize_ctx(ctx)

    case validate_tiles(tiles, size) do
      :ok ->
        cond do
          Board.solved?(tiles, size) ->
            next_ctx = %{ctx | phase: :done, intent: nil}

            status =
              StatusBuilder.build(next_ctx, tiles, tiles,
                plan_state: :executing,
                notes: ["Puzzle is already solved."],
                backend: :slide16,
                backend_meta: %{}
              )

            {:done, next_ctx, status}

          true ->
            do_next_step(tiles, size, ctx)
        end

      {:error, reason} ->
        Logger.debug(
          "solver.failed reason=#{inspect(reason)} backend=slide16 size=#{size} " <>
            "board_hash=#{board_hash(tiles)} board=#{format_board_rows(tiles, size)}"
        )

        status =
          StatusBuilder.build(ctx, tiles, tiles,
            plan_state: :stuck,
            notes: ["Invalid board."],
            backend: :slide16,
            backend_meta: %{}
          )

        {:error, reason, ctx, status}
    end
  end

  defp do_next_step(tiles, size, ctx) do
    intent = %{
      kind: :slide16_step,
      description: "Slide16 search selecting next move"
    }

    ctx = %{ctx | phase: :solving, intent: intent}

    case choose_move_slide16(tiles, size, ctx) do
      {:ok, move, backend_meta, backend_notes} ->
        {from, to} = move
        next_tiles = Board.swap(tiles, from, to)
        next_phase = if(Board.solved?(next_tiles, size), do: :done, else: :solving)
        next_intent = if(next_phase == :done, do: nil, else: intent)

        next_ctx =
          ctx
          |> Map.put(:phase, next_phase)
          |> Map.put(:intent, next_intent)
          |> Map.put(:steps, ctx.steps + 1)
          |> Map.put(:last_move, move)

        status =
          StatusBuilder.build(next_ctx, tiles, next_tiles,
            plan_state: :executing,
            notes: backend_notes,
            backend: :slide16,
            backend_meta: backend_meta
          )

        {:ok, move, next_ctx, status}

      {:error, reason, backend_meta, backend_notes} ->
        Logger.debug(
          "solver.failed reason=#{inspect(reason)} backend=slide16 size=#{size} " <>
            "phase=#{ctx.phase} steps=#{ctx.steps} " <>
            "board_hash=#{board_hash(tiles)} board=#{format_board_rows(tiles, size)}"
        )

        status =
          StatusBuilder.build(ctx, tiles, tiles,
            plan_state: :stuck,
            notes: backend_notes ++ ["No valid action available."],
            backend: :slide16,
            backend_meta: backend_meta
          )

        {:error, reason, ctx, status}
    end
  end

  defp choose_move_slide16(tiles, size, ctx) do
    forbidden_move = inverse_move(Map.get(ctx, :last_move))

    case Slide16Backend.choose_move(tiles, size, forbid_move: forbidden_move) do
      {:ok, move, meta, notes} ->
        {:ok, move, meta, notes}

      {:error, reason, meta, notes} when is_tuple(forbidden_move) ->
        case Slide16Backend.choose_move(tiles, size) do
          {:ok, move, retry_meta, retry_notes} ->
            merged_notes = notes ++ retry_notes ++ ["Slide16 retry without inverse guard."]
            {:ok, move, retry_meta, merged_notes}

          {:error, retry_reason, retry_meta, retry_notes} ->
            merged_notes = notes ++ retry_notes
            {:error, retry_reason || reason, retry_meta || meta, merged_notes}
        end

      {:error, reason, meta, notes} ->
        {:error, reason, meta, notes}
    end
  end

  # --- Context ---

  defp normalize_ctx(ctx) do
    ctx
    |> Map.put_new(:phase, :solving)
    |> Map.put_new(:intent, nil)
    |> Map.put_new(:steps, 0)
    |> Map.put_new(:backend, nil)
    |> Map.put_new(:last_move, nil)
  end

  defp inverse_move({from, to}) when is_integer(from) and is_integer(to), do: {to, from}
  defp inverse_move(_), do: nil

  defp board_hash(tiles) when is_tuple(tiles), do: :erlang.phash2(tiles)
  defp board_hash(tiles) when is_list(tiles), do: :erlang.phash2(List.to_tuple(tiles))
  defp board_hash(tiles), do: :erlang.phash2(tiles)

  defp format_board_rows(tiles, size) do
    tiles
    |> Enum.chunk_every(size)
    |> Enum.map_join("|", fn row -> Enum.join(row, ",") end)
  end

  defp validate_tiles(tiles, size) do
    expected = size * size

    cond do
      length(tiles) != expected ->
        {:error, {:invalid_board, :wrong_size}}

      Enum.sort(tiles) != Enum.to_list(0..(expected - 1)) ->
        {:error, {:invalid_board, :invalid_tile_set}}

      not Board.solvable?(tiles, size) ->
        {:error, {:invalid_board, :unsolvable}}

      true ->
        :ok
    end
  end
end
