defmodule ProjectionDemos.Puzzle.Solver do
  @moduledoc """
  Constructive solver for NxN sliding puzzles using a human-style method:
  1. Solve rows top-to-bottom (except last 2)
  2. Solve columns left-to-right in the remaining 2 rows (except last 2 cols)
  3. Solve the final 2x2 with bounded BFS
  """

  alias ProjectionDemos.Puzzle.Board

  @doc """
  Computes a move sequence to solve the puzzle.

  Returns `{:ok, moves}` on success or `{:error, reason}` on failure.
  Each move is `{blank_pos, neighbor_pos}` and always swaps the blank with an adjacent tile.
  """
  def plan(tiles, size) do
    if Board.solved?(tiles, size) do
      {:ok, []}
    else
      case do_plan(tiles, size) do
        {:ok, final_tiles, moves} ->
          if Board.solved?(final_tiles, size) do
            {:ok, moves}
          else
            {:error, {:unsolved_final_board, final_tiles}}
          end

        {:error, _reason} = error ->
          error
      end
    end
  end

  defp do_plan(tiles, size) do
    locked = MapSet.new()

    with {:ok, tiles, moves, locked} <- solve_rows(tiles, size, locked),
         {:ok, tiles, moves, locked} <- solve_columns(tiles, size, moves, locked),
         {:ok, tiles, moves} <- solve_final_2x2(tiles, size, moves, locked) do
      {:ok, tiles, moves}
    end
  end

  # --- Row solving ---

  defp solve_rows(tiles, size, locked) do
    Enum.reduce_while(phase_indices(size), {:ok, tiles, [], locked}, fn row, {:ok, t, m, l} ->
      case solve_row(t, size, row, m, l) do
        {:ok, next_tiles, next_moves, next_locked} ->
          {:cont, {:ok, next_tiles, next_moves, next_locked}}

        {:error, _reason} = error ->
          {:halt, error}
      end
    end)
  end

  defp solve_row(tiles, size, row, moves, locked) do
    with {:ok, tiles, moves, locked} <- place_row_single_tiles(tiles, size, row, moves, locked),
         {:ok, tiles, moves, locked} <- solve_row_pair(tiles, size, row, moves, locked) do
      {:ok, tiles, moves, locked}
    end
  end

  defp place_row_single_tiles(tiles, size, row, moves, locked) do
    Enum.reduce_while(phase_indices(size), {:ok, tiles, moves, locked}, fn col, {:ok, t, m, l} ->
      tile_id = row * size + col + 1
      target_pos = row * size + col

      case move_tile_to(t, size, tile_id, target_pos, l) do
        {:ok, new_moves, new_tiles} ->
          {:cont, {:ok, new_tiles, m ++ new_moves, MapSet.put(l, target_pos)}}

        {:error, _reason} = error ->
          {:halt, error}
      end
    end)
  end

  defp solve_row_pair(tiles, size, row, moves, locked) do
    second_last_col = size - 2
    last_col = size - 1

    tile_a_id = row * size + second_last_col + 1
    tile_b_id = row * size + last_col + 1

    pos_a = Board.to_index({row, second_last_col}, size)
    pos_b = Board.to_index({row, last_col}, size)

    if Enum.at(tiles, pos_a) == tile_a_id and Enum.at(tiles, pos_b) == tile_b_id do
      {:ok, tiles, moves, locked |> MapSet.put(pos_a) |> MapSet.put(pos_b)}
    else
      # Row pair setup target:
      # tile_a at BL (below pos_a), tile_b at pos_a, blank at pos_b.
      temp_a = Board.to_index({row + 1, second_last_col}, size)

      with {:ok, setup_moves, setup_tiles} <-
             bfs_pair_setup(tiles, size, tile_a_id, tile_b_id, temp_a, pos_a, pos_b, locked),
           :ok <- validate_pair_setup(setup_tiles, tile_a_id, tile_b_id, temp_a, pos_a, pos_b),
           {:ok, final_moves, final_tiles} <-
             apply_pair_finish(setup_tiles, pos_a, pos_b, temp_a, size) do
        {:ok, final_tiles, moves ++ setup_moves ++ final_moves,
         locked |> MapSet.put(pos_a) |> MapSet.put(pos_b)}
      end
    end
  end

  # --- Column pair solving (for last 2 rows) ---

  defp solve_columns(tiles, size, moves, locked) do
    top_row = size - 2

    Enum.reduce_while(phase_indices(size), {:ok, tiles, moves, locked}, fn col, {:ok, t, m, l} ->
      case solve_column_pair(t, size, top_row, col, m, l) do
        {:ok, next_tiles, next_moves, next_locked} ->
          {:cont, {:ok, next_tiles, next_moves, next_locked}}

        {:error, _reason} = error ->
          {:halt, error}
      end
    end)
  end

  defp solve_column_pair(tiles, size, top_row, col, moves, locked) do
    tile_a_id = top_row * size + col + 1
    tile_b_id = (top_row + 1) * size + col + 1

    pos_a = Board.to_index({top_row, col}, size)
    pos_b = Board.to_index({top_row + 1, col}, size)

    if Enum.at(tiles, pos_a) == tile_a_id and Enum.at(tiles, pos_b) == tile_b_id do
      {:ok, tiles, moves, locked |> MapSet.put(pos_a) |> MapSet.put(pos_b)}
    else
      # Column pair setup target:
      # tile_a at TR (right of pos_a), tile_b at pos_a, blank at pos_b.
      temp_a = Board.to_index({top_row, col + 1}, size)

      with {:ok, setup_moves, setup_tiles} <-
             bfs_pair_setup(tiles, size, tile_a_id, tile_b_id, temp_a, pos_a, pos_b, locked),
           :ok <- validate_pair_setup(setup_tiles, tile_a_id, tile_b_id, temp_a, pos_a, pos_b),
           {:ok, final_moves, final_tiles} <-
             apply_pair_finish(setup_tiles, pos_a, pos_b, temp_a, size) do
        {:ok, final_tiles, moves ++ setup_moves ++ final_moves,
         locked |> MapSet.put(pos_a) |> MapSet.put(pos_b)}
      end
    end
  end

  defp validate_pair_setup(tiles, tile_a_id, tile_b_id, target_a, target_b, target_blank) do
    cond do
      Enum.at(tiles, target_a) != tile_a_id ->
        {:error, {:pair_setup_failed, :tile_a_not_in_target, tile_a_id, target_a}}

      Enum.at(tiles, target_b) != tile_b_id ->
        {:error, {:pair_setup_failed, :tile_b_not_in_target, tile_b_id, target_b}}

      Board.blank_index(tiles) != target_blank ->
        {:error, {:pair_setup_failed, :blank_not_in_target, target_blank}}

      true ->
        :ok
    end
  end

  defp apply_pair_finish(tiles, pos_a, pos_b, temp_a, size) do
    cond do
      Board.blank_index(tiles) != pos_b ->
        {:error, {:pair_finish_failed, :blank_not_at_expected_start, pos_b}}

      not Board.adjacent?(pos_b, pos_a, size) ->
        {:error, {:pair_finish_failed, :non_adjacent_swap, pos_b, pos_a}}

      not Board.adjacent?(pos_a, temp_a, size) ->
        {:error, {:pair_finish_failed, :non_adjacent_swap, pos_a, temp_a}}

      true ->
        tiles = Board.swap(tiles, pos_b, pos_a)
        tiles = Board.swap(tiles, pos_a, temp_a)
        {:ok, [{pos_b, pos_a}, {pos_a, temp_a}], tiles}
    end
  end

  # --- Final 2x2 ---

  defp solve_final_2x2(tiles, size, moves, locked) do
    positions = [
      Board.to_index({size - 2, size - 2}, size),
      Board.to_index({size - 2, size - 1}, size),
      Board.to_index({size - 1, size - 2}, size),
      Board.to_index({size - 1, size - 1}, size)
    ]

    expected =
      Enum.map(positions, fn pos ->
        {r, c} = Board.to_rc(pos, size)
        if r == size - 1 and c == size - 1, do: 0, else: r * size + c + 1
      end)

    current = Enum.map(positions, &Enum.at(tiles, &1))

    if current == expected do
      {:ok, tiles, moves}
    else
      position_set = MapSet.new(positions)
      blank = Board.blank_index(tiles)

      with {:ok, m_blank, tiles} <-
             ensure_blank_in_final_2x2(
               tiles,
               size,
               blank,
               position_set,
               List.last(positions),
               locked
             ),
           {:ok, bfs_moves} <- bfs_2x2(tiles, size, positions, expected) do
        final_tiles = apply_moves(tiles, bfs_moves)
        final_state = Enum.map(positions, &Enum.at(final_tiles, &1))

        if final_state == expected do
          {:ok, final_tiles, moves ++ m_blank ++ bfs_moves}
        else
          {:error, {:final_2x2_validation_failed, final_state, expected}}
        end
      end
    end
  end

  defp ensure_blank_in_final_2x2(tiles, size, blank, position_set, target, locked) do
    if MapSet.member?(position_set, blank) do
      {:ok, [], tiles}
    else
      route_blank(tiles, size, target, locked)
    end
  end

  defp bfs_2x2(tiles, _size, positions, expected) do
    current = Enum.map(positions, &Enum.at(tiles, &1))
    if current == expected, do: {:ok, []}, else: do_bfs_2x2(tiles, positions, expected)
  end

  defp do_bfs_2x2(tiles, positions, expected) do
    position_set = MapSet.new(positions)
    size = round(:math.sqrt(length(tiles)))
    queue = :queue.in({tiles, []}, :queue.new())
    visited = MapSet.new([tile_key(tiles, positions)])
    search_2x2(queue, visited, size, positions, position_set, expected)
  end

  defp search_2x2(queue, visited, size, positions, position_set, expected) do
    case :queue.out(queue) do
      {:empty, _} ->
        {:error, :final_2x2_unreachable}

      {{:value, {tiles, moves_rev}}, rest} ->
        blank = Board.blank_index(tiles)

        blank
        |> Board.neighbors(size)
        |> Enum.filter(&MapSet.member?(position_set, &1))
        |> Enum.reduce_while({rest, visited}, fn neighbor, {q, v} ->
          new_tiles = Board.swap(tiles, blank, neighbor)
          new_moves_rev = [{blank, neighbor} | moves_rev]
          state = Enum.map(positions, &Enum.at(new_tiles, &1))

          if state == expected do
            {:halt, {:found, Enum.reverse(new_moves_rev)}}
          else
            key = tile_key(new_tiles, positions)

            if MapSet.member?(v, key) do
              {:cont, {q, v}}
            else
              {:cont, {:queue.in({new_tiles, new_moves_rev}, q), MapSet.put(v, key)}}
            end
          end
        end)
        |> case do
          {:found, result} -> {:ok, result}
          {q, v} -> search_2x2(q, v, size, positions, position_set, expected)
        end
    end
  end

  defp tile_key(tiles, positions), do: Enum.map(positions, &Enum.at(tiles, &1))

  # --- Core primitives ---

  # Move a tile to a target position using BFS over (tile_pos, blank_pos).
  defp move_tile_to(tiles, size, tile_id, target_pos, locked) do
    tile_pos = Board.tile_index(tiles, tile_id)
    blank_pos = Board.blank_index(tiles)

    cond do
      is_nil(tile_pos) ->
        {:error, {:invalid_board, {:tile_not_found, tile_id}}}

      is_nil(blank_pos) ->
        {:error, {:invalid_board, :blank_not_found}}

      tile_pos == target_pos ->
        {:ok, [], tiles}

      true ->
        case bfs_move_tile(tile_pos, blank_pos, target_pos, size, locked) do
          {:ok, move_list} ->
            final_tiles = apply_moves(tiles, move_list)
            {:ok, move_list, final_tiles}

          {:error, _reason} = error ->
            error
        end
    end
  end

  # BFS over (tile_pos, blank_pos). State transition is one blank swap.
  defp bfs_move_tile(tile_pos, blank_pos, target_pos, size, locked) do
    init_state = {tile_pos, blank_pos}
    queue = :queue.in({init_state, []}, :queue.new())
    visited = MapSet.new([init_state])

    do_bfs_move_tile(queue, visited, target_pos, size, locked)
  end

  defp do_bfs_move_tile(queue, visited, target_pos, size, locked) do
    case :queue.out(queue) do
      {:empty, _} ->
        {:error, {:tile_path_unreachable, target_pos}}

      {{:value, {{tile_pos, blank_pos}, moves_rev}}, rest} ->
        blank_pos
        |> Board.neighbors(size)
        |> Enum.reject(&MapSet.member?(locked, &1))
        |> Enum.reduce_while({rest, visited}, fn neighbor, {q, v} ->
          {new_tile_pos, new_blank_pos} =
            if neighbor == tile_pos do
              {blank_pos, tile_pos}
            else
              {tile_pos, neighbor}
            end

          new_move = {blank_pos, neighbor}
          new_moves_rev = [new_move | moves_rev]
          new_state = {new_tile_pos, new_blank_pos}

          if new_tile_pos == target_pos do
            {:halt, {:found, Enum.reverse(new_moves_rev)}}
          else
            if MapSet.member?(v, new_state) do
              {:cont, {q, v}}
            else
              {:cont, {:queue.in({new_state, new_moves_rev}, q), MapSet.put(v, new_state)}}
            end
          end
        end)
        |> case do
          {:found, result} -> {:ok, result}
          {q, v} -> do_bfs_move_tile(q, v, target_pos, size, locked)
        end
    end
  end

  # BFS over {tile_a_pos, tile_b_pos, blank_pos} for robust pair setup.
  defp bfs_pair_setup(
         tiles,
         size,
         tile_a_id,
         tile_b_id,
         target_a,
         target_b,
         target_blank,
         locked
       ) do
    tile_a_pos = Board.tile_index(tiles, tile_a_id)
    tile_b_pos = Board.tile_index(tiles, tile_b_id)
    blank_pos = Board.blank_index(tiles)

    cond do
      is_nil(tile_a_pos) ->
        {:error, {:invalid_board, {:tile_not_found, tile_a_id}}}

      is_nil(tile_b_pos) ->
        {:error, {:invalid_board, {:tile_not_found, tile_b_id}}}

      is_nil(blank_pos) ->
        {:error, {:invalid_board, :blank_not_found}}

      true ->
        init_state = {tile_a_pos, tile_b_pos, blank_pos}

        if pair_setup_goal?(init_state, target_a, target_b, target_blank) do
          {:ok, [], tiles}
        else
          queue = :queue.in({init_state, []}, :queue.new())
          visited = MapSet.new([init_state])

          case do_bfs_pair_setup(queue, visited, size, target_a, target_b, target_blank, locked) do
            {:ok, moves} ->
              {:ok, moves, apply_moves(tiles, moves)}

            {:error, _reason} = error ->
              error
          end
        end
    end
  end

  defp do_bfs_pair_setup(queue, visited, size, target_a, target_b, target_blank, locked) do
    case :queue.out(queue) do
      {:empty, _} ->
        {:error, {:pair_setup_unreachable, target_a, target_b, target_blank}}

      {{:value, {{tile_a_pos, tile_b_pos, blank_pos}, moves_rev}}, rest} ->
        blank_pos
        |> Board.neighbors(size)
        |> Enum.reject(&MapSet.member?(locked, &1))
        |> Enum.reduce_while({rest, visited}, fn neighbor, {q, v} ->
          {new_tile_a_pos, new_tile_b_pos, new_blank_pos} =
            cond do
              neighbor == tile_a_pos ->
                {blank_pos, tile_b_pos, tile_a_pos}

              neighbor == tile_b_pos ->
                {tile_a_pos, blank_pos, tile_b_pos}

              true ->
                {tile_a_pos, tile_b_pos, neighbor}
            end

          new_state = {new_tile_a_pos, new_tile_b_pos, new_blank_pos}
          new_moves_rev = [{blank_pos, neighbor} | moves_rev]

          if pair_setup_goal?(new_state, target_a, target_b, target_blank) do
            {:halt, {:found, Enum.reverse(new_moves_rev)}}
          else
            if MapSet.member?(v, new_state) do
              {:cont, {q, v}}
            else
              {:cont, {:queue.in({new_state, new_moves_rev}, q), MapSet.put(v, new_state)}}
            end
          end
        end)
        |> case do
          {:found, result} -> {:ok, result}
          {q, v} -> do_bfs_pair_setup(q, v, size, target_a, target_b, target_blank, locked)
        end
    end
  end

  defp pair_setup_goal?({tile_a_pos, tile_b_pos, blank_pos}, target_a, target_b, target_blank) do
    tile_a_pos == target_a and tile_b_pos == target_b and blank_pos == target_blank
  end

  defp route_blank(tiles, size, target_pos, avoid) do
    blank = Board.blank_index(tiles)

    if blank == target_pos do
      {:ok, [], tiles}
    else
      case Board.bfs_path(blank, target_pos, size, avoid) do
        nil ->
          {:error, {:blank_route_unreachable, blank, target_pos}}

        steps ->
          {moves_rev, final_tiles, _} =
            Enum.reduce(steps, {[], tiles, blank}, fn next_pos, {m, t, current_blank} ->
              {[{current_blank, next_pos} | m], Board.swap(t, current_blank, next_pos), next_pos}
            end)

          {:ok, Enum.reverse(moves_rev), final_tiles}
      end
    end
  end

  defp apply_moves(tiles, moves) do
    Enum.reduce(moves, tiles, fn {a, b}, t -> Board.swap(t, a, b) end)
  end

  defp phase_indices(size) when size >= 3, do: 0..(size - 3)
  defp phase_indices(_size), do: []
end
