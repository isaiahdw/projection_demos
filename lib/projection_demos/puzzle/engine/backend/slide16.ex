defmodule ProjectionDemos.Puzzle.Engine.Backend.Slide16 do
  @moduledoc """
  Standalone 4x4 sliding-puzzle backend.

  This backend searches directly on board states (no teacher/policy coupling)
  and returns one legal next move.
  """

  alias ProjectionDemos.Puzzle.Board

  @n 4
  @state_len @n * @n
  @goal Enum.to_list(1..15) ++ [0]
  @goal_tuple List.to_tuple(@goal)
  @default_timeout_ms 150
  @default_node_cap 150_000
  @default_use_linear_conflict true
  @check_stride 128

  @type move :: {non_neg_integer(), non_neg_integer()}

  @spec choose_move(list(non_neg_integer()), pos_integer(), keyword()) ::
          {:ok, {non_neg_integer(), non_neg_integer()}, map(), list(String.t())}
          | {:error, atom(), map(), list(String.t())}
  def choose_move(tiles, size, opts \\ []) do
    case next_move(tiles, size, opts) do
      {:ok, move, meta} ->
        {:ok, move, meta, ["Slide16 chose move #{format_move(move)}."]}

      {:error, reason, meta} ->
        {:error, reason, meta, ["Slide16 failed with #{inspect(reason)}."]}
    end
  end

  @spec next_move(list(non_neg_integer()), pos_integer(), keyword()) ::
          {:ok, move(), map()} | {:error, atom(), map()}
  def next_move(board, size \\ @n, opts \\ [])
      when is_list(board) and is_integer(size) and is_list(opts) do
    timeout_ms =
      opts
      |> Keyword.get(:timeout_ms, @default_timeout_ms)
      |> normalize_positive_int(@default_timeout_ms)

    node_cap =
      opts
      |> Keyword.get(:node_cap, @default_node_cap)
      |> normalize_positive_int(@default_node_cap)

    use_linear_conflict =
      opts
      |> Keyword.get(:use_linear_conflict, @default_use_linear_conflict)
      |> normalize_boolean(@default_use_linear_conflict)

    forbid_move =
      opts
      |> Keyword.get(:forbid_move, nil)
      |> normalize_optional_move()

    cond do
      size != @n ->
        {:error, :unsupported_size, %{size: size}}

      length(board) != @state_len ->
        {:error, :invalid_board, %{}}

      Enum.sort(board) != Enum.to_list(0..(@state_len - 1)) ->
        {:error, :invalid_board, %{}}

      board == @goal ->
        {:error, :already_solved, %{}}

      not solvable?(board) ->
        {:error, :unsolvable, %{}}

      true ->
        run_bounded_search(
          board,
          timeout_ms,
          node_cap,
          precompute(),
          use_linear_conflict,
          forbid_move
        )
    end
  end

  defp run_bounded_search(
         board,
         timeout_ms,
         node_cap,
         prep,
         use_linear_conflict,
         forbid_move
       ) do
    blank = Enum.find_index(board, &(&1 == 0))
    start_state = List.to_tuple(board)
    start_manhattan = manhattan_distance(start_state, prep.manhattan_table)

    start_h =
      if use_linear_conflict do
        start_manhattan + linear_conflict(start_state, prep) * 2
      else
        start_manhattan
      end

    deadline_ms = now_ms() + timeout_ms
    key = {blank, start_state}

    open = :gb_sets.singleton({start_h, start_h, 0, start_manhattan, 0, start_state, blank, nil})
    seen = %{key => 0}

    search_loop(
      open,
      seen,
      1,
      0,
      deadline_ms,
      node_cap,
      nil,
      prep,
      use_linear_conflict,
      forbid_move
    )
    |> case do
      {:ok, move, meta} ->
        {:ok, move, Map.put(meta, :heuristic_start, start_h)}

      {:error, reason, meta} ->
        {:error, reason, Map.put(meta, :heuristic_start, start_h)}
    end
  end

  defp search_loop(
         open,
         seen,
         seq,
         expanded,
         deadline_ms,
         node_cap,
         best,
         prep,
         use_linear_conflict,
         forbid_move
       ) do
    cond do
      :gb_sets.is_empty(open) ->
        best_or_error(:constructive_stuck, expanded, best)

      expanded >= node_cap ->
        best_or_error(:node_cap, expanded, best)

      rem(expanded, @check_stride) == 0 and now_ms() >= deadline_ms ->
        best_or_error(:timeout, expanded, best)

      true ->
        {{f, h_val, g, manhattan, _ord, state, blank, first_move}, open_rest} =
          :gb_sets.take_smallest(open)

        best = maybe_track_best(best, first_move, f, h_val, g)

        if state == @goal_tuple do
          case first_move do
            {from, to} = move when is_integer(from) and is_integer(to) ->
              {:ok, move,
               %{
                 resolution: :goal,
                 nodes_expanded: expanded + 1,
                 depth_found: g,
                 halt_reason: nil
               }}

            _ ->
              {:error, :already_solved,
               %{
                 resolution: :error,
                 nodes_expanded: expanded + 1,
                 depth_found: nil,
                 halt_reason: :already_solved
               }}
          end
        else
          {open_next, seen_next, seq_next} =
            expand_neighbors(
              open_rest,
              seen,
              seq,
              state,
              blank,
              first_move,
              g,
              manhattan,
              prep,
              use_linear_conflict,
              forbid_move
            )

          search_loop(
            open_next,
            seen_next,
            seq_next,
            expanded + 1,
            deadline_ms,
            node_cap,
            best,
            prep,
            use_linear_conflict,
            forbid_move
          )
        end
    end
  end

  defp expand_neighbors(
         open,
         seen,
         seq,
         state,
         blank,
         first_move,
         g,
         manhattan,
         prep,
         use_linear_conflict,
         forbid_move
       ) do
    g_next = g + 1
    neighbors = elem(prep.neighbors_by_blank, blank)

    do_expand_neighbors(
      neighbors,
      0,
      tuple_size(neighbors),
      open,
      seen,
      seq,
      state,
      blank,
      first_move,
      g_next,
      manhattan,
      prep,
      use_linear_conflict,
      forbid_move
    )
  end

  defp do_expand_neighbors(
         _neighbors,
         index,
         count,
         open,
         seen,
         seq,
         _state,
         _blank,
         _first_move,
         _g_next,
         _manhattan,
         _prep,
         _use_linear_conflict,
         _forbid_move
       )
       when index >= count do
    {open, seen, seq}
  end

  defp do_expand_neighbors(
         neighbors,
         index,
         count,
         open,
         seen,
         seq,
         state,
         blank,
         first_move,
         g_next,
         manhattan,
         prep,
         use_linear_conflict,
         forbid_move
       ) do
    next_blank = elem(neighbors, index)
    next_state = swap_tuple(state, blank, next_blank)
    key = {next_blank, next_state}

    {open, seen, seq} =
      if should_skip_root_move?(first_move, blank, next_blank, forbid_move) do
        {open, seen, seq}
      else
        case Map.get(seen, key) do
          prev_g when is_integer(prev_g) and prev_g <= g_next ->
            {open, seen, seq}

          _ ->
            moved_tile = elem(state, next_blank)

            next_manhattan =
              next_manhattan(manhattan, moved_tile, next_blank, blank, prep.manhattan_table)

            next_h =
              if use_linear_conflict do
                next_manhattan + linear_conflict(next_state, prep) * 2
              else
                next_manhattan
              end

            next_f = g_next + next_h
            root_move = if(is_nil(first_move), do: {blank, next_blank}, else: first_move)

            {
              :gb_sets.add(
                {next_f, next_h, g_next, next_manhattan, seq, next_state, next_blank, root_move},
                open
              ),
              Map.put(seen, key, g_next),
              seq + 1
            }
        end
      end

    do_expand_neighbors(
      neighbors,
      index + 1,
      count,
      open,
      seen,
      seq,
      state,
      blank,
      first_move,
      g_next,
      manhattan,
      prep,
      use_linear_conflict,
      forbid_move
    )
  end

  defp maybe_track_best(nil, nil, _f, _h, _g), do: nil

  defp maybe_track_best(nil, first_move, f, h, g) do
    %{move: first_move, f: f, h: h, g: g}
  end

  defp maybe_track_best(best, nil, _f, _h, _g), do: best

  defp maybe_track_best(best, first_move, f, h, g) do
    if {f, h, g} < {best.f, best.h, best.g} do
      %{move: first_move, f: f, h: h, g: g}
    else
      best
    end
  end

  defp best_or_error(reason, expanded, nil) do
    {:error, reason,
     %{
       resolution: :error,
       nodes_expanded: expanded,
       depth_found: nil,
       halt_reason: reason
     }}
  end

  defp best_or_error(reason, expanded, %{move: move, h: h, g: g}) do
    {:ok, move,
     %{
       resolution: :best_so_far,
       best_so_far: true,
       nodes_expanded: expanded,
       depth_found: g,
       best_h: h,
       best_g: g,
       halt_reason: reason
     }}
  end

  defp should_skip_root_move?(first_move, blank, next_blank, {forbid_from, forbid_to})
       when is_integer(forbid_from) and is_integer(forbid_to) do
    is_nil(first_move) and blank == forbid_from and next_blank == forbid_to
  end

  defp should_skip_root_move?(_first_move, _blank, _next_blank, _forbid_move), do: false

  defp manhattan_distance(state, table) do
    do_manhattan_distance(state, table, 0, @state_len, 0)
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

  defp linear_conflict(state, prep) do
    row_conflicts(state, prep) + col_conflicts(state, prep)
  end

  defp row_conflicts(state, prep) do
    do_row_conflicts(state, prep.goal_row_by_tile, prep.goal_col_by_tile, 0, 0)
  end

  defp do_row_conflicts(_state, _goal_rows, _goal_cols, row, acc) when row >= @n, do: acc

  defp do_row_conflicts(state, goal_rows, goal_cols, row, acc) do
    goals = row_goal_cols(state, row, goal_rows, goal_cols)
    do_row_conflicts(state, goal_rows, goal_cols, row + 1, acc + inversions(goals))
  end

  defp row_goal_cols(state, row, goal_rows, goal_cols) do
    row_start = row * @n
    do_row_goal_cols(state, row_start, 0, row, goal_rows, goal_cols, [])
  end

  defp do_row_goal_cols(_state, _row_start, col, _row, _goal_rows, _goal_cols, acc)
       when col >= @n,
       do: Enum.reverse(acc)

  defp do_row_goal_cols(state, row_start, col, row, goal_rows, goal_cols, acc) do
    tile = elem(state, row_start + col)

    next_acc =
      cond do
        tile == 0 -> acc
        elem(goal_rows, tile) == row -> [elem(goal_cols, tile) | acc]
        true -> acc
      end

    do_row_goal_cols(state, row_start, col + 1, row, goal_rows, goal_cols, next_acc)
  end

  defp col_conflicts(state, prep) do
    do_col_conflicts(state, prep.goal_row_by_tile, prep.goal_col_by_tile, 0, 0)
  end

  defp do_col_conflicts(_state, _goal_rows, _goal_cols, col, acc) when col >= @n, do: acc

  defp do_col_conflicts(state, goal_rows, goal_cols, col, acc) do
    goals = col_goal_rows(state, col, goal_rows, goal_cols)
    do_col_conflicts(state, goal_rows, goal_cols, col + 1, acc + inversions(goals))
  end

  defp col_goal_rows(state, col, goal_rows, goal_cols) do
    do_col_goal_rows(state, col, 0, goal_rows, goal_cols, [])
  end

  defp do_col_goal_rows(_state, _col, row, _goal_rows, _goal_cols, acc) when row >= @n,
    do: Enum.reverse(acc)

  defp do_col_goal_rows(state, col, row, goal_rows, goal_cols, acc) do
    tile = elem(state, row * @n + col)

    next_acc =
      cond do
        tile == 0 -> acc
        elem(goal_cols, tile) == col -> [elem(goal_rows, tile) | acc]
        true -> acc
      end

    do_col_goal_rows(state, col, row + 1, goal_rows, goal_cols, next_acc)
  end

  defp solvable?(board) do
    inversions =
      board
      |> Enum.reject(&(&1 == 0))
      |> inversions()

    if rem(@n, 2) == 1 do
      rem(inversions, 2) == 0
    else
      blank_row_from_bottom =
        board
        |> Enum.find_index(&(&1 == 0))
        |> then(fn blank -> @n - div(blank, @n) end)

      if rem(blank_row_from_bottom, 2) == 0 do
        rem(inversions, 2) == 1
      else
        rem(inversions, 2) == 0
      end
    end
  end

  defp inversions(values), do: do_inversions(values, 0)

  defp do_inversions([], acc), do: acc

  defp do_inversions([head | tail], acc) do
    do_inversions(tail, acc + Enum.count(tail, &(&1 < head)))
  end

  defp swap_tuple(state, i, j) do
    a = elem(state, i)
    b = elem(state, j)
    state |> put_elem(i, b) |> put_elem(j, a)
  end

  defp precompute do
    key = {__MODULE__, :precompute}

    case :persistent_term.get(key, :missing) do
      :missing ->
        pre = %{
          neighbors_by_blank: neighbors_by_blank(),
          manhattan_table: manhattan_table(),
          goal_row_by_tile: goal_row_by_tile(),
          goal_col_by_tile: goal_col_by_tile()
        }

        :persistent_term.put(key, pre)
        pre

      pre ->
        pre
    end
  end

  defp neighbors_by_blank do
    0..(@state_len - 1)
    |> Enum.map(fn pos ->
      Board.neighbors(pos, @n)
      |> Enum.sort()
      |> List.to_tuple()
    end)
    |> List.to_tuple()
  end

  defp manhattan_table do
    zeroes = List.duplicate(0, @state_len) |> List.to_tuple()

    0..(@state_len - 1)
    |> Enum.map(fn tile ->
      if tile == 0 do
        zeroes
      else
        goal_pos = tile - 1
        {goal_row, goal_col} = Board.to_rc(goal_pos, @n)

        0..(@state_len - 1)
        |> Enum.map(fn pos ->
          {row, col} = Board.to_rc(pos, @n)
          abs(row - goal_row) + abs(col - goal_col)
        end)
        |> List.to_tuple()
      end
    end)
    |> List.to_tuple()
  end

  defp goal_row_by_tile do
    0..(@state_len - 1)
    |> Enum.map(fn tile ->
      if tile == 0, do: 0, else: div(tile - 1, @n)
    end)
    |> List.to_tuple()
  end

  defp goal_col_by_tile do
    0..(@state_len - 1)
    |> Enum.map(fn tile ->
      if tile == 0, do: 0, else: rem(tile - 1, @n)
    end)
    |> List.to_tuple()
  end

  defp normalize_positive_int(value, _default) when is_integer(value) and value > 0, do: value
  defp normalize_positive_int(_value, default), do: default
  defp normalize_boolean(value, _default) when is_boolean(value), do: value
  defp normalize_boolean(_value, default), do: default
  defp normalize_optional_move({from, to}) when is_integer(from) and is_integer(to), do: {from, to}
  defp normalize_optional_move(_), do: nil

  defp format_move({from, to}), do: "{#{from},#{to}}"

  defp now_ms, do: System.monotonic_time(:millisecond)
end
