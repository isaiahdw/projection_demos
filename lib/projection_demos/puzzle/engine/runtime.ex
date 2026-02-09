defmodule ProjectionDemos.Puzzle.Engine.Runtime do
  @moduledoc """
  Runtime orchestrator for puzzle-solving backends.

  This module keeps lightweight step context and delegates move selection
  to backend engines.
  """

  alias ProjectionDemos.Puzzle.Board
  alias ProjectionDemos.Puzzle.Engine.Backend.PolicyCnn, as: PolicyCnnBackend
  alias ProjectionDemos.Puzzle.Engine.Backend.Slide16, as: Slide16Backend
  alias ProjectionDemos.Puzzle.Engine.Backend.Teacher, as: TeacherBackend
  alias ProjectionDemos.Puzzle.StatusBuilder
  require Logger

  @config_owner ProjectionDemos.Puzzle.Solver

  @doc "Convenience wrapper around `next_step/3` with an empty context."
  def next_move(tiles, size) do
    case next_step(tiles, size, %{}) do
      {:ok, move, _next_ctx, _status} -> {:ok, move}
      {:done, _next_ctx, _status} -> :done
      {:error, reason, _next_ctx, _status} -> {:error, reason}
    end
  end

  @doc "Returns configured backend label used by default."
  def strategy_label do
    case configured_backend() do
      :policy_cnn -> "policy_cnn"
      :teacher -> "teacher"
      :slide16 -> "slide16"
      :auto -> "auto"
    end
  end

  @doc "Clears cached CNN params."
  def clear_policy_cache do
    PolicyCnnBackend.clear_cache()
  end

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
                backend: backend_for_ctx(next_ctx),
                backend_meta: %{}
              )

            {:done, next_ctx, status}

          true ->
            do_next_step(tiles, size, ctx)
        end

      {:error, reason} ->
        Logger.debug(
          "solver.failed reason=#{inspect(reason)} backend=#{backend_for_ctx(ctx)} size=#{size} " <>
            "board_hash=#{board_hash(tiles)} board=#{format_board_rows(tiles, size)}"
        )

        status =
          StatusBuilder.build(ctx, tiles, tiles,
            plan_state: :stuck,
            notes: ["Invalid board."],
            backend: backend_for_ctx(ctx),
            backend_meta: %{}
          )

        {:error, reason, ctx, status}
    end
  end

  defp do_next_step(tiles, size, ctx) do
    ctx = %{ctx | phase: :solving, intent: intent_for_backend(backend_for_ctx(ctx))}

    case choose_move(tiles, size, ctx) do
      {:ok, move, backend_used, backend_meta, backend_notes} ->
        {from, to} = move
        next_tiles = Board.swap(tiles, from, to)
        next_phase = if(Board.solved?(next_tiles, size), do: :done, else: :solving)
        next_intent = if(next_phase == :done, do: nil, else: intent_for_backend(backend_used))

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
            backend: backend_used,
            backend_meta: backend_meta
          )

        {:ok, move, next_ctx, status}

      {:error, reason, backend_used, backend_meta, backend_notes} ->
        Logger.debug(
          "solver.failed reason=#{inspect(reason)} backend=#{backend_used} size=#{size} " <>
            "phase=#{ctx.phase} steps=#{ctx.steps} " <>
            "board_hash=#{board_hash(tiles)} board=#{format_board_rows(tiles, size)}"
        )

        status =
          StatusBuilder.build(ctx, tiles, tiles,
            plan_state: :stuck,
            notes: backend_notes ++ ["No valid action available."],
            backend: backend_used,
            backend_meta: backend_meta
          )

        {:error, reason, ctx, status}
    end
  end

  # --- Backend orchestration ---

  defp choose_move(tiles, size, ctx) do
    case backend_for_ctx(ctx) do
      :teacher ->
        case choose_move_backend(:teacher, tiles, size) do
          {:ok, move, meta, notes} -> {:ok, move, :teacher, meta, notes}
          {:error, reason, meta, notes} -> {:error, reason, :teacher, meta, notes}
        end

      :policy_cnn ->
        case choose_move_backend(:policy_cnn, tiles, size) do
          {:ok, move, meta, notes} -> {:ok, move, :policy_cnn, meta, notes}
          {:error, reason, meta, notes} -> {:error, reason, :policy_cnn, meta, notes}
        end

      :slide16 ->
        choose_move_slide16(tiles, size, ctx)

      :auto ->
        try_backend_order([:teacher, :policy_cnn, :slide16], tiles, size, [])
    end
  end

  defp choose_move_backend(:teacher, tiles, size) do
    TeacherBackend.choose_move(tiles, size, solver_teacher_opts())
  end

  defp choose_move_backend(:policy_cnn, tiles, size) do
    PolicyCnnBackend.choose_move(tiles, size)
  end

  defp choose_move_backend(:slide16, tiles, size) do
    choose_move_backend(:slide16, tiles, size, [])
  end

  defp choose_move_backend(:slide16, tiles, size, opts) do
    Slide16Backend.choose_move(tiles, size, opts)
  end

  defp choose_move_slide16(tiles, size, ctx) do
    forbidden_move = inverse_move(Map.get(ctx, :last_move))

    case choose_move_backend(:slide16, tiles, size, forbid_move: forbidden_move) do
      {:ok, move, meta, notes} ->
        {:ok, move, :slide16, meta, notes}

      {:error, reason, meta, notes} when is_tuple(forbidden_move) ->
        case choose_move_backend(:slide16, tiles, size) do
          {:ok, move, retry_meta, retry_notes} ->
            merged_notes = notes ++ retry_notes ++ ["Slide16 retry without inverse guard."]
            {:ok, move, :slide16, retry_meta, merged_notes}

          {:error, retry_reason, retry_meta, retry_notes} ->
            merged_notes = notes ++ retry_notes
            {:error, retry_reason || reason, :slide16, retry_meta || meta, merged_notes}
        end

      {:error, reason, meta, notes} ->
        {:error, reason, :slide16, meta, notes}
    end
  end

  defp try_backend_order([], _tiles, _size, notes) do
    {:error, :no_valid_action, :auto, %{}, notes}
  end

  defp try_backend_order([backend | rest], tiles, size, notes) do
    case choose_move_backend(backend, tiles, size) do
      {:ok, move, meta, backend_notes} ->
        {:ok, move, backend, meta, notes ++ backend_notes}

      {:error, reason, meta, backend_notes} ->
        retry_note = "#{backend} backend failed with #{inspect(reason)}."
        merged_notes = notes ++ backend_notes ++ [retry_note]

        case rest do
          [] -> {:error, :no_valid_action, backend, meta, merged_notes}
          _ -> try_backend_order(rest, tiles, size, merged_notes)
        end
    end
  end

  defp backend_for_ctx(ctx) do
    ctx_backend = Map.get(ctx, :backend)

    case ctx_backend do
      :teacher -> :teacher
      "teacher" -> :teacher
      :policy_cnn -> :policy_cnn
      "policy_cnn" -> :policy_cnn
      :slide16 -> :slide16
      "slide16" -> :slide16
      :auto -> :auto
      "auto" -> :auto
      _ -> configured_backend()
    end
  end

  defp configured_backend do
    opts = Application.get_env(:projection_demos, @config_owner, [])

    raw =
      cond do
        is_list(opts) and Keyword.has_key?(opts, :backend) -> Keyword.get(opts, :backend)
        is_list(opts) and Keyword.has_key?(opts, :strategy) -> Keyword.get(opts, :strategy)
        true -> :auto
      end

    case raw do
      :teacher -> :teacher
      :policy_cnn -> :policy_cnn
      :slide16 -> :slide16
      :auto -> :auto
      "teacher" -> :teacher
      "policy_cnn" -> :policy_cnn
      "slide16" -> :slide16
      "auto" -> :auto
      _ -> :auto
    end
  end

  defp solver_teacher_opts do
    case Application.get_env(:projection_demos, @config_owner, []) do
      opts when is_list(opts) -> Keyword.get(opts, :teacher_opts, [])
      _ -> []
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

  # --- Intent ---

  defp intent_for_backend(:teacher) do
    %{
      kind: :teacher_step,
      tile_ids: [],
      target_positions: [],
      description: "Teacher search selecting next move"
    }
  end

  defp intent_for_backend(:policy_cnn) do
    %{
      kind: :policy_step,
      tile_ids: [],
      target_positions: [],
      description: "Policy model selecting next move"
    }
  end

  defp intent_for_backend(:slide16) do
    %{
      kind: :slide16_step,
      tile_ids: [],
      target_positions: [],
      description: "Slide16 search selecting next move"
    }
  end

  defp intent_for_backend(_backend) do
    %{
      kind: :solve,
      tile_ids: [],
      target_positions: [],
      description: "Selecting next move"
    }
  end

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
