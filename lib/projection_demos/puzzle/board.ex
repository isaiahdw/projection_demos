defmodule ProjectionDemos.Puzzle.Board do
  @moduledoc "Grid operations for the sliding puzzle."

  @doc "Returns the solved tile configuration."
  def solved(size), do: Enum.to_list(1..(size * size - 1)) ++ [0]

  @doc "Returns true if tiles are in solved order."
  def solved?(tiles, size), do: tiles == solved(size)

  @doc "Returns the index of the blank (0) tile."
  def blank_index(tiles), do: Enum.find_index(tiles, &(&1 == 0))

  @doc "Returns the index of a given tile value."
  def tile_index(tiles, tile_id), do: Enum.find_index(tiles, &(&1 == tile_id))

  @doc "Converts a flat index to {row, col}."
  def to_rc(index, size), do: {div(index, size), rem(index, size)}

  @doc "Converts {row, col} to flat index."
  def to_index({row, col}, size), do: row * size + col

  @doc "Returns indices adjacent to the given index."
  def neighbors(index, size) do
    {row, col} = to_rc(index, size)

    [
      if(row > 0, do: index - size),
      if(row < size - 1, do: index + size),
      if(col > 0, do: index - 1),
      if(col < size - 1, do: index + 1)
    ]
    |> Enum.reject(&is_nil/1)
  end

  @doc "Returns true if two indices are adjacent on the grid."
  def adjacent?(a, b, size), do: b in neighbors(a, size)

  @doc "Swaps tiles at two positions."
  def swap(tiles, i, j) do
    val_i = Enum.at(tiles, i)
    val_j = Enum.at(tiles, j)

    tiles
    |> List.replace_at(i, val_j)
    |> List.replace_at(j, val_i)
  end

  @doc "Slides the tile at the given index into the blank. Returns {:ok, new_tiles} or :invalid."
  def tap(tiles, index, size) do
    blank = blank_index(tiles)

    if adjacent?(index, blank, size) do
      {:ok, swap(tiles, index, blank)}
    else
      :invalid
    end
  end

  @doc "BFS shortest path on a size x size grid, avoiding positions in `avoid`. Returns list of positions (excluding `from`) or nil."
  def bfs_path(from, to, _size, _avoid) when from == to, do: []

  def bfs_path(from, to, size, avoid) do
    avoid = MapSet.delete(avoid, to)
    queue = :queue.in({from, []}, :queue.new())
    visited = MapSet.new([from]) |> MapSet.union(avoid)
    do_bfs(queue, to, size, visited)
  end

  defp do_bfs(queue, target, size, visited) do
    case :queue.out(queue) do
      {:empty, _} ->
        nil

      {{:value, {current, path}}, rest} ->
        current
        |> neighbors(size)
        |> Enum.reject(&MapSet.member?(visited, &1))
        |> Enum.reduce_while({rest, visited}, fn neighbor, {q, v} ->
          new_path = path ++ [neighbor]

          if neighbor == target do
            {:halt, {:found, new_path}}
          else
            {:cont, {:queue.in({neighbor, new_path}, q), MapSet.put(v, neighbor)}}
          end
        end)
        |> case do
          {:found, result} -> result
          {new_queue, new_visited} -> do_bfs(new_queue, target, size, new_visited)
        end
    end
  end
end
