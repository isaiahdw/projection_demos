defmodule ProjectionDemos.Puzzle.Engine.Backend.Teacher do
  @moduledoc """
  Deterministic IDA*-based teacher for sliding puzzle next-move labels.

  This module is intended for training data generation only.
  """

  alias ProjectionDemos.Puzzle.Board

  @default_timeout_ms 1_000
  @default_node_cap 2_000_000
  @default_max_depth_cap 120
  @default_use_linear_conflict true
  @default_prefer_no_inverse true
  @default_check_stride 256
  @default_pass_a_timeout_ms 25
  @default_pass_a_node_cap 150_000

  @type move :: {non_neg_integer(), non_neg_integer()}

  @spec choose_move(list(non_neg_integer()), pos_integer(), keyword()) ::
          {:ok, {non_neg_integer(), non_neg_integer()}, map(), list(String.t())}
          | {:error, atom(), map(), list(String.t())}
  def choose_move(tiles, size, opts \\ []) do
    case next_move(tiles, size, opts) do
      {:ok, move, meta} ->
        {:ok, move, meta, ["Teacher chose move #{format_move(move)}."]}

      {:error, reason, meta} ->
        {:error, :teacher_failed, meta,
         [
           "Teacher failed with #{inspect(reason)}.",
           "Teacher meta: nodes=#{meta.nodes_expanded} elapsed_ms=#{meta.elapsed_ms}"
         ]}
    end
  end

  @doc """
  Returns the number of blank moves needed to solve the board.

  Notes:
  - On strict goal discovery, this is the exact optimal distance.
  - If search exits via timeout/node cap and best-so-far fallback is used,
    the returned value is an estimate.
  """
  @spec moves_to_solve(list(non_neg_integer()), pos_integer(), keyword()) ::
          {:ok, non_neg_integer(), map()} | {:error, atom(), map()}
  def moves_to_solve(tiles, size \\ 4, opts \\ []) do
    case next_move(tiles, size, opts) do
      {:ok, _move, %{depth_found: depth} = meta} when is_integer(depth) and depth >= 0 ->
        {:ok, depth, meta}

      {:ok, _move, meta} ->
        {:error, :distance_unknown, meta}

      {:error, :already_solved, meta} ->
        {:ok, 0, Map.put(meta, :depth_found, 0)}

      {:error, reason, meta} ->
        {:error, reason, meta}
    end
  end

  @doc """
  Returns the next teacher move for `tiles`.

  Returns:
  - `{:ok, move, meta}`
  - `{:error, reason, meta}`
  """
  @spec next_move(list(non_neg_integer()), pos_integer(), keyword()) ::
          {:ok, move(), map()} | {:error, atom(), map()}
  def next_move(tiles, size \\ 4, opts \\ [])
      when is_list(tiles) and is_integer(size) and size > 1 do
    opts = normalize_opts(opts)
    started_ms = now_ms()

    with :ok <- validate_tiles(tiles, size),
         :ok <- ensure_solvable(tiles, size),
         false <- Board.solved?(tiles, size) do
      start_state = List.to_tuple(tiles)
      blank = Board.blank_index(tiles)
      prep = precompute(size)
      h0 = heuristic(start_state, size, prep, opts.use_linear_conflict)

      search = %{
        size: size,
        prep: prep,
        goal_state: goal_state(size),
        nodes_expanded: 0,
        max_depth_cap: opts.max_depth_cap,
        check_stride: opts.check_stride,
        prefer_no_inverse: opts.prefer_no_inverse,
        use_linear_conflict: opts.use_linear_conflict,
        depth_cap_hit: false,
        resolution: :error,
        best_so_far_used: false,
        best_f: nil,
        best_h: nil,
        best_g: nil,
        pass: nil,
        halt_reason: nil
      }

      {result, pass_meta} = run_search_two_pass(start_state, blank, h0, search, opts)

      case result do
        {:ok, move, depth_found, threshold_end, final_search} ->
          elapsed_ms = elapsed_since(started_ms)

          {:ok, move,
           build_meta(
             h0,
             h0,
             threshold_end,
             final_search.nodes_expanded,
             depth_found,
             elapsed_ms,
             nil,
             final_search.depth_cap_hit,
             Map.merge(pass_meta, meta_from_final_search(final_search))
           )}

        {:error, reason, threshold_end, final_search} ->
          elapsed_ms = elapsed_since(started_ms)

          {:error, reason,
           build_meta(
             h0,
             h0,
             threshold_end,
             final_search.nodes_expanded,
             nil,
             elapsed_ms,
             reason,
             final_search.depth_cap_hit,
             Map.merge(pass_meta, meta_from_final_search(final_search))
           )}
      end
    else
      true ->
        elapsed_ms = elapsed_since(started_ms)

        {:error, :already_solved,
         build_meta(nil, nil, nil, 0, nil, elapsed_ms, :already_solved, false)}

      {:error, reason} ->
        elapsed_ms = elapsed_since(started_ms)
        {:error, reason, build_meta(nil, nil, nil, 0, nil, elapsed_ms, reason, false)}
    end
  end

  defp normalize_opts(opts) do
    check_stride =
      opts
      |> Keyword.get(:check_stride, @default_check_stride)
      |> normalize_check_stride()

    timeout_ms =
      normalize_positive_int(
        Keyword.get(opts, :timeout_ms, @default_timeout_ms),
        @default_timeout_ms
      )

    node_cap =
      normalize_positive_int(Keyword.get(opts, :node_cap, @default_node_cap), @default_node_cap)

    pass_b_timeout_default = timeout_ms

    pass_b_timeout_ms =
      opts
      |> Keyword.get(:pass_b_timeout_ms, pass_b_timeout_default)
      |> normalize_positive_int(pass_b_timeout_default)

    pass_b_node_default = node_cap

    pass_b_node_cap =
      opts
      |> Keyword.get(:pass_b_node_cap, pass_b_node_default)
      |> normalize_positive_int(pass_b_node_default)

    pass_a_timeout_default = min(pass_b_timeout_ms, @default_pass_a_timeout_ms)

    pass_a_timeout_ms =
      opts
      |> Keyword.get(:pass_a_timeout_ms, pass_a_timeout_default)
      |> normalize_positive_int(pass_a_timeout_default)

    pass_a_node_default = min(pass_b_node_cap, @default_pass_a_node_cap)

    pass_a_node_cap =
      opts
      |> Keyword.get(:pass_a_node_cap, pass_a_node_default)
      |> normalize_positive_int(pass_a_node_default)

    %{
      timeout_ms: timeout_ms,
      node_cap: node_cap,
      pass_a_timeout_ms: min(pass_a_timeout_ms, pass_b_timeout_ms),
      pass_a_node_cap: min(pass_a_node_cap, pass_b_node_cap),
      pass_b_timeout_ms: pass_b_timeout_ms,
      pass_b_node_cap: pass_b_node_cap,
      max_depth_cap:
        normalize_positive_int(
          Keyword.get(opts, :max_depth_cap, @default_max_depth_cap),
          @default_max_depth_cap
        ),
      use_linear_conflict: Keyword.get(opts, :use_linear_conflict, @default_use_linear_conflict),
      prefer_no_inverse: Keyword.get(opts, :prefer_no_inverse, @default_prefer_no_inverse),
      check_stride: check_stride,
      avoid_board_hashes: normalize_avoid_board_hashes(Keyword.get(opts, :avoid_board_hashes, []))
    }
  end

  defp build_meta(
         heuristic_start,
         threshold_start,
         threshold_end,
         nodes_expanded,
         depth_found,
         elapsed_ms,
         reason,
         depth_cap_hit,
         extra \\ %{}
       ) do
    Map.merge(
      %{
        heuristic_start: heuristic_start,
        threshold_start: threshold_start,
        threshold_end: threshold_end,
        nodes_expanded: nodes_expanded,
        depth_found: depth_found,
        elapsed_ms: elapsed_ms,
        reason: reason,
        depth_cap_hit: depth_cap_hit
      },
      extra
    )
  end

  defp run_search_two_pass(start_state, blank, h0, base_search, opts) do
    pass_a_search =
      base_search
      |> Map.put(:deadline_ms, now_ms() + opts.pass_a_timeout_ms)
      |> Map.put(:node_cap, opts.pass_a_node_cap)
      |> Map.put(:pass, :a)

    pass_a_result = run_search(start_state, blank, h0, pass_a_search, opts)

    cond do
      goal_result?(pass_a_result) ->
        {pass_a_result, %{pass: :a}}

      true ->
        pass_b_search =
          base_search
          |> Map.put(:deadline_ms, now_ms() + opts.pass_b_timeout_ms)
          |> Map.put(:node_cap, opts.pass_b_node_cap)
          |> Map.put(:pass, :b)

        pass_b_result = run_search(start_state, blank, h0, pass_b_search, opts)

        case pass_b_result do
          {:ok, _move, _depth, _threshold, _search} ->
            {pass_b_result, %{pass: :b, first_pass_reason: result_reason(pass_a_result)}}

          {:error, _reason, _threshold, _search} ->
            case pass_a_result do
              {:ok, _move, _depth, _threshold, _search} ->
                {pass_a_result,
                 %{
                   pass: :a_best_after_b_error,
                   first_pass_reason: result_reason(pass_a_result),
                   second_pass_reason: result_reason(pass_b_result)
                 }}

              _ ->
                {pass_b_result, %{pass: :b, first_pass_reason: result_reason(pass_a_result)}}
            end
        end
    end
  end

  defp goal_result?({:ok, _move, _depth, _threshold, %{resolution: :goal}}), do: true
  defp goal_result?(_result), do: false

  defp result_reason({:error, reason, _threshold, _search}), do: reason

  defp result_reason({:ok, _move, _depth, _threshold, %{resolution: :best_so_far}}),
    do: :best_so_far

  defp result_reason({:ok, _move, _depth, _threshold, _search}), do: :ok

  defp meta_from_final_search(final_search) do
    %{
      best_so_far: final_search.best_so_far_used || false,
      pass: final_search.pass,
      halt_reason: final_search.halt_reason,
      best_f: final_search.best_f,
      best_h: final_search.best_h,
      best_g: final_search.best_g
    }
  end

  defp run_search(start_state, blank, h0, search, opts) do
    planner = %{
      prep: search.prep,
      goal_state: search.goal_state,
      size: search.size,
      node_cap: search.node_cap,
      check_stride: search.check_stride,
      deadline_ms: search.deadline_ms,
      expanded: 0,
      avoid_board_hashes: opts.avoid_board_hashes,
      max_depth_cap: search.max_depth_cap,
      prefer_no_inverse: search.prefer_no_inverse,
      use_linear_conflict: search.use_linear_conflict,
      resolution: nil,
      depth_found: nil,
      halt_reason: nil,
      depth_cap_hit: false,
      best_so_far_used: false,
      best_first_move: nil,
      best_f: :infinity,
      best_h: :infinity,
      best_g: :infinity
    }

    manhattan0 = manhattan_distance(start_state, search.prep.manhattan_table)

    case run_ida_star(start_state, blank, manhattan0, h0, planner) do
      {:ok, move, depth_found, threshold_end, planner} ->
        case validate_next_move(
               Tuple.to_list(start_state),
               planner.size,
               move,
               planner.prep.neighbors_by_blank
             ) do
          :ok ->
            final_search = finalize_search(search, planner, :goal)
            {:ok, move, depth_found || final_search.depth_found, threshold_end, final_search}

          {:error, :teacher_invalid_move} ->
            final_search =
              finalize_search(search, planner, :error)
              |> Map.put(
                :halt_reason,
                {:teacher_invalid_move,
                 invalid_move_meta(Tuple.to_list(start_state), planner.size, move)}
              )

            {:error, :teacher_invalid_move, threshold_end, final_search}
        end

      {:error, reason, threshold_end, planner} ->
        final_search =
          finalize_search(search, planner, :error)
          |> Map.put(:halt_reason, reason)

        {:error, reason, threshold_end, final_search}
    end
  end

  defp run_ida_star(start_state, blank, manhattan0, h0, planner) do
    cond do
      is_nil(blank) ->
        {:error, :invalid_board, h0, planner}

      start_state == planner.goal_state ->
        {:error, :already_solved, h0, planner}

      true ->
        ida_iter(start_state, blank, manhattan0, h0, h0, planner)
    end
  end

  defp ida_iter(start_state, blank, manhattan0, h0, threshold, planner) do
    h = threshold_start_h(start_state, planner, manhattan0)

    case dfs_ida(start_state, blank, nil, nil, 0, manhattan0, h, threshold, planner) do
      {:found, move, depth, planner} ->
        {:ok, move, depth, threshold, planner}

      {:bound, :infinity, planner} ->
        reason = if planner.depth_cap_hit, do: :depth_cap, else: :constructive_stuck
        {:error, reason, threshold, planner}

      {:bound, next_threshold, planner}
      when is_integer(next_threshold) and next_threshold > threshold ->
        ida_iter(start_state, blank, manhattan0, h0, next_threshold, planner)

      {:bound, _next_threshold, planner} ->
        {:error, :constructive_stuck, threshold, planner}

      {:error, reason, planner} ->
        best_so_far_or_error(reason, threshold, planner)
    end
  end

  defp threshold_start_h(state, planner, manhattan) do
    if planner.use_linear_conflict do
      manhattan + linear_conflict(state, planner.size, planner.prep) * 2
    else
      manhattan
    end
  end

  defp dfs_ida(state, blank, parent_blank, first_move, g, manhattan, h, threshold, planner) do
    case planner_tick(planner) do
      {:ok, planner} ->
        planner = maybe_track_best_candidate(planner, first_move, g, h)
        f = g + h

        cond do
          f > threshold ->
            {:bound, f, planner}

          state == planner.goal_state ->
            if is_nil(first_move) do
              {:error, :already_solved, planner}
            else
              {:found, first_move, g, %{planner | resolution: :goal, depth_found: g}}
            end

          g >= planner.max_depth_cap ->
            {:bound, :infinity, %{planner | depth_cap_hit: true}}

          true ->
            neighbors = elem(planner.prep.neighbors_by_blank, blank)

            dfs_neighbors(
              neighbors,
              0,
              tuple_size(neighbors),
              state,
              blank,
              parent_blank,
              first_move,
              g,
              manhattan,
              threshold,
              planner,
              :infinity
            )
        end

      {:error, reason, planner} ->
        {:error, reason, planner}
    end
  end

  defp dfs_neighbors(
         _neighbors,
         index,
         count,
         _state,
         _blank,
         _parent_blank,
         _first_move,
         _g,
         _manhattan,
         _threshold,
         planner,
         min_bound
       )
       when index >= count do
    {:bound, min_bound, planner}
  end

  defp dfs_neighbors(
         neighbors,
         index,
         count,
         state,
         blank,
         parent_blank,
         first_move,
         g,
         manhattan,
         threshold,
         planner,
         min_bound
       ) do
    next_blank = elem(neighbors, index)

    skip_inverse =
      planner.prefer_no_inverse and is_integer(parent_blank) and next_blank == parent_blank

    if skip_inverse do
      dfs_neighbors(
        neighbors,
        index + 1,
        count,
        state,
        blank,
        parent_blank,
        first_move,
        g,
        manhattan,
        threshold,
        planner,
        min_bound
      )
    else
      next_state = swap_tuple(state, blank, next_blank)
      next_hash = :erlang.phash2(next_state)

      root_step? = is_nil(first_move)
      skip_root_hash? = root_step? and MapSet.member?(planner.avoid_board_hashes, next_hash)

      if skip_root_hash? do
        dfs_neighbors(
          neighbors,
          index + 1,
          count,
          state,
          blank,
          parent_blank,
          first_move,
          g,
          manhattan,
          threshold,
          planner,
          min_bound
        )
      else
        moved_tile = elem(state, next_blank)

        next_manhattan =
          next_manhattan(manhattan, moved_tile, next_blank, blank, planner.prep.manhattan_table)

        next_h =
          if planner.use_linear_conflict do
            next_manhattan + linear_conflict(next_state, planner.size, planner.prep) * 2
          else
            next_manhattan
          end

        next_first_move = if(root_step?, do: {blank, next_blank}, else: first_move)

        case dfs_ida(
               next_state,
               next_blank,
               blank,
               next_first_move,
               g + 1,
               next_manhattan,
               next_h,
               threshold,
               planner
             ) do
          {:found, _move, _depth, _planner} = found ->
            found

          {:error, _reason, _planner} = error ->
            error

          {:bound, bound, planner} ->
            dfs_neighbors(
              neighbors,
              index + 1,
              count,
              state,
              blank,
              parent_blank,
              first_move,
              g,
              manhattan,
              threshold,
              planner,
              min_bound(min_bound, bound)
            )
        end
      end
    end
  end

  defp min_bound(:infinity, right), do: right
  defp min_bound(left, :infinity), do: left
  defp min_bound(left, right), do: min(left, right)

  defp best_so_far_or_error(reason, threshold, planner) when reason in [:timeout, :node_cap] do
    case planner.best_first_move do
      nil ->
        {:error, reason, threshold, %{planner | halt_reason: reason}}

      move ->
        {:ok, move, normalize_best_metric(planner.best_g), threshold,
         %{
           planner
           | resolution: :best_so_far,
             best_so_far_used: true,
             halt_reason: reason,
             depth_found: normalize_best_metric(planner.best_g)
         }}
    end
  end

  defp best_so_far_or_error(reason, threshold, planner), do: {:error, reason, threshold, planner}

  defp finalize_search(search, planner, default_resolution) do
    Map.merge(search, %{
      nodes_expanded: planner.expanded,
      resolution: planner.resolution || default_resolution,
      depth_found: planner.depth_found,
      best_so_far_used: planner.best_so_far_used || false,
      best_f: normalize_best_metric(planner.best_f),
      best_h: normalize_best_metric(planner.best_h),
      best_g: normalize_best_metric(planner.best_g),
      halt_reason: planner.halt_reason,
      depth_cap_hit: planner.depth_cap_hit || false
    })
  end

  defp normalize_best_metric(:infinity), do: nil
  defp normalize_best_metric(value), do: value

  defp planner_tick(planner) do
    expanded = planner.expanded + 1
    planner = %{planner | expanded: expanded}

    cond do
      expanded >= planner.node_cap ->
        {:error, :node_cap, planner}

      rem(expanded, planner.check_stride) == 0 and now_ms() >= planner.deadline_ms ->
        {:error, :timeout, planner}

      true ->
        {:ok, planner}
    end
  end

  defp maybe_track_best_candidate(planner, nil, _g, _h), do: planner

  defp maybe_track_best_candidate(planner, first_move, g, h) do
    f = g + h

    if better_candidate?(planner, f, h, g) do
      %{planner | best_first_move: first_move, best_f: f, best_h: h, best_g: g}
    else
      planner
    end
  end

  defp better_candidate?(%{best_f: :infinity}, _f, _h, _g), do: true

  defp better_candidate?(planner, f, h, g) do
    {f, h, g} < {planner.best_f, planner.best_h, planner.best_g}
  end

  defp heuristic(state, size, prep, use_linear_conflict) do
    manhattan = manhattan_distance(state, prep.manhattan_table)

    if use_linear_conflict do
      manhattan + linear_conflict(state, size, prep) * 2
    else
      manhattan
    end
  end

  defp manhattan_distance(state, table) do
    do_manhattan_distance(state, table, 0, tuple_size(state), 0)
  end

  defp do_manhattan_distance(_state, _table, pos, limit, acc) when pos >= limit, do: acc

  defp do_manhattan_distance(state, table, pos, limit, acc) do
    tile = elem(state, pos)

    next_acc =
      if tile == 0 do
        acc
      else
        acc + elem(elem(table, tile), pos)
      end

    do_manhattan_distance(state, table, pos + 1, limit, next_acc)
  end

  defp next_manhattan(h, 0, _from_pos, _to_pos, _table), do: h

  defp next_manhattan(h, tile, from_pos, to_pos, table) do
    h - elem(elem(table, tile), from_pos) + elem(elem(table, tile), to_pos)
  end

  defp linear_conflict(state, size, prep) do
    row_conflicts =
      Enum.reduce(0..(size - 1), 0, fn row, acc ->
        goals =
          Enum.reduce(0..(size - 1), [], fn col, inner ->
            tile = elem(state, row * size + col)

            if tile > 0 and elem(prep.goal_row_by_tile, tile) == row do
              [elem(prep.goal_col_by_tile, tile) | inner]
            else
              inner
            end
          end)
          |> Enum.reverse()

        acc + inversions(goals)
      end)

    col_conflicts =
      Enum.reduce(0..(size - 1), 0, fn col, acc ->
        goals =
          Enum.reduce(0..(size - 1), [], fn row, inner ->
            tile = elem(state, row * size + col)

            if tile > 0 and elem(prep.goal_col_by_tile, tile) == col do
              [elem(prep.goal_row_by_tile, tile) | inner]
            else
              inner
            end
          end)
          |> Enum.reverse()

        acc + inversions(goals)
      end)

    row_conflicts + col_conflicts
  end

  defp precompute(size) do
    key = {__MODULE__, :precompute, size}

    case :persistent_term.get(key, :missing) do
      :missing ->
        pre = %{
          neighbors_by_blank: neighbors_by_blank(size),
          manhattan_table: manhattan_table(size),
          goal_row_by_tile: goal_row_by_tile(size),
          goal_col_by_tile: goal_col_by_tile(size)
        }

        :persistent_term.put(key, pre)
        pre

      pre ->
        pre
    end
  end

  defp neighbors_by_blank(size) do
    last = size * size - 1

    0..last
    |> Enum.map(fn pos ->
      Board.neighbors(pos, size)
      |> Enum.sort()
      |> List.to_tuple()
    end)
    |> List.to_tuple()
  end

  defp manhattan_table(size) do
    last = size * size - 1
    zeroes = List.duplicate(0, size * size) |> List.to_tuple()

    0..last
    |> Enum.map(fn tile ->
      if tile == 0 do
        zeroes
      else
        goal_pos = tile - 1
        {goal_row, goal_col} = Board.to_rc(goal_pos, size)

        0..last
        |> Enum.map(fn pos ->
          {row, col} = Board.to_rc(pos, size)
          abs(row - goal_row) + abs(col - goal_col)
        end)
        |> List.to_tuple()
      end
    end)
    |> List.to_tuple()
  end

  defp goal_row_by_tile(size) do
    last = size * size - 1

    0..last
    |> Enum.map(fn tile -> if tile == 0, do: 0, else: div(tile - 1, size) end)
    |> List.to_tuple()
  end

  defp goal_col_by_tile(size) do
    last = size * size - 1

    0..last
    |> Enum.map(fn tile -> if tile == 0, do: 0, else: rem(tile - 1, size) end)
    |> List.to_tuple()
  end

  defp goal_state(size), do: Board.solved(size) |> List.to_tuple()

  defp validate_next_move(tiles, size, {from, to}, _neighbors_by_blank) when is_list(tiles) do
    blank = Board.blank_index(tiles)

    cond do
      is_nil(blank) ->
        {:error, :teacher_invalid_move}

      from != blank ->
        {:error, :teacher_invalid_move}

      from < 0 or from >= size * size ->
        {:error, :teacher_invalid_move}

      true ->
        if adjacent_positions?(from, to, size),
          do: :ok,
          else: {:error, :teacher_invalid_move}
    end
  end

  defp validate_next_move(_tiles, _size, _move, _neighbors_by_blank),
    do: {:error, :teacher_invalid_move}

  defp invalid_move_meta(tiles, size, move) do
    blank = Board.blank_index(tiles)

    {from, to} =
      case move do
        {f, t} when is_integer(f) and is_integer(t) -> {f, t}
        _ -> {nil, nil}
      end

    %{
      blank: blank,
      move: move,
      board_hash: :erlang.phash2(List.to_tuple(tiles)),
      from_matches_blank: is_integer(from) and from == blank,
      adjacent: is_integer(from) and is_integer(to) and adjacent_positions?(from, to, size),
      legal_moves_from_blank: legal_moves_from_blank(blank, size)
    }
  end

  defp legal_moves_from_blank(blank, size) when is_integer(blank) and blank >= 0 do
    up = if blank >= size, do: [blank - size], else: []
    down = if blank < size * (size - 1), do: [blank + size], else: []
    left = if rem(blank, size) > 0, do: [blank - 1], else: []
    right = if rem(blank, size) < size - 1, do: [blank + 1], else: []
    up ++ down ++ left ++ right
  end

  defp legal_moves_from_blank(_, _), do: []

  defp adjacent_positions?(from, to, size) do
    cond do
      to == from - size and from >= size ->
        true

      to == from + size and from < size * (size - 1) ->
        true

      to == from - 1 and rem(from, size) > 0 ->
        true

      to == from + 1 and rem(from, size) < size - 1 ->
        true

      true ->
        false
    end
  end

  defp inversions(values) do
    values
    |> Enum.with_index()
    |> Enum.reduce(0, fn {v, i}, acc ->
      acc + Enum.count(Enum.drop(values, i + 1), &(&1 < v))
    end)
  end

  defp swap_tuple(state, i, j) do
    a = elem(state, i)
    b = elem(state, j)
    state |> put_elem(i, b) |> put_elem(j, a)
  end

  defp validate_tiles(tiles, size) do
    expected = size * size

    cond do
      length(tiles) != expected ->
        {:error, :invalid_board}

      Enum.sort(tiles) != Enum.to_list(0..(expected - 1)) ->
        {:error, :invalid_board}

      is_nil(Board.blank_index(tiles)) ->
        {:error, :invalid_board}

      true ->
        :ok
    end
  end

  defp ensure_solvable(tiles, size) do
    if Board.solvable?(tiles, size), do: :ok, else: {:error, :unsolvable}
  end

  defp normalize_avoid_board_hashes(%MapSet{} = hashes), do: hashes
  defp normalize_avoid_board_hashes(hashes) when is_list(hashes), do: MapSet.new(hashes)
  defp normalize_avoid_board_hashes(_), do: MapSet.new()

  defp normalize_positive_int(value, _default) when is_integer(value) and value > 0, do: value
  defp normalize_positive_int(_value, default), do: default

  defp normalize_check_stride(value) when is_integer(value) and value > 0, do: value
  defp normalize_check_stride(_), do: @default_check_stride

  defp format_move({from, to}), do: "{#{from},#{to}}"

  defp elapsed_since(started_ms), do: max(now_ms() - started_ms, 0)
  defp now_ms, do: System.monotonic_time(:millisecond)
end
