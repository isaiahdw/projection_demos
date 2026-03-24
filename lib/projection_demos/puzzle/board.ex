defmodule ProjectionDemos.Puzzle.Board do
  @moduledoc "Grid operations for the sliding puzzle."

  @type action :: 0 | 1 | 2 | 3

  alias ProjectionDemos.Puzzle.Solver

  @doc "Returns the solved tile configuration."
  def solved(size), do: Enum.to_list(1..(size * size - 1)) ++ [0]

  @doc "Suggests the next tile to move. Returns `{:ok, tile_pos, tile_id}` or `:error`."
  def hint(tiles, size) do
    case Solver.next_step(tiles, size, %{backend: :slide16}) do
      {:ok, {from, to}, _ctx, _status} ->
        blank = blank_index(tiles)
        tile_pos = if from == blank, do: to, else: from
        {:ok, tile_pos, Enum.at(tiles, tile_pos)}

      _ ->
        with blank when not is_nil(blank) <- blank_index(tiles),
             [tile_pos | _] <- neighbors(blank, size) do
          {:ok, tile_pos, Enum.at(tiles, tile_pos)}
        else
          _ -> :error
        end
    end
  end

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

  @doc "Returns true if `tiles` is solvable for an NxN puzzle."
  @spec solvable?([integer()], pos_integer()) :: boolean()
  def solvable?(tiles, size) when is_list(tiles) and is_integer(size) and size > 1 do
    if length(tiles) != size * size do
      false
    else
      inversions = count_inversions(tiles)
      blank_row_from_bottom = blank_row_from_bottom(tiles, size)

      cond do
        is_nil(blank_row_from_bottom) ->
          false

        rem(size, 2) == 1 ->
          rem(inversions, 2) == 0

        rem(blank_row_from_bottom, 2) == 0 ->
          rem(inversions, 2) == 1

        true ->
          rem(inversions, 2) == 0
      end
    end
  end

  @doc "Returns a shuffled board for the given size."
  @spec shuffle(pos_integer(), non_neg_integer() | nil) :: [integer()]
  def shuffle(size, num_moves \\ nil) when is_integer(size) and size > 1 do
    # 80..140 moves is visually random on 4x4 while keeping solver playback practical.
    num_moves = num_moves || Enum.random(80..140)
    tiles = solved(size)

    tiles
    |> do_shuffle(size, num_moves, -1)
    |> ensure_solvable_and_unsolved(size, num_moves)
  end

  @doc "Converts a move tuple `{from, to}` into action id: 0=up,1=down,2=left,3=right."
  @spec move_to_action({non_neg_integer(), non_neg_integer()}, pos_integer()) :: action()
  def move_to_action({from, to}, size) do
    {fr, fc} = to_rc(from, size)
    {tr, tc} = to_rc(to, size)

    cond do
      tr == fr - 1 and tc == fc -> 0
      tr == fr + 1 and tc == fc -> 1
      tr == fr and tc == fc - 1 -> 2
      tr == fr and tc == fc + 1 -> 3
      true -> raise ArgumentError, "move is not a single-step neighbor: {#{from},#{to}}"
    end
  end

  @doc "Returns legal action ids from the given blank position."
  @spec legal_actions_from_blank(non_neg_integer(), pos_integer()) :: [action()]
  def legal_actions_from_blank(blank, size) do
    {r, c} = to_rc(blank, size)

    []
    |> maybe_add(r > 0, 0)
    |> maybe_add(r < size - 1, 1)
    |> maybe_add(c > 0, 2)
    |> maybe_add(c < size - 1, 3)
    |> Enum.reverse()
  end

  @doc "Returns a 0/1 legal-action mask `[up, down, left, right]` for the current blank."
  @spec legal_action_mask(non_neg_integer(), pos_integer()) :: [0 | 1]
  def legal_action_mask(blank, size) do
    legal = legal_actions_from_blank(blank, size) |> MapSet.new()

    Enum.map(0..3, fn action ->
      if MapSet.member?(legal, action), do: 1, else: 0
    end)
  end

  @doc "Returns the target blank position for an action or `nil` if action is illegal."
  @spec neighbor_for_action(non_neg_integer(), pos_integer(), action()) :: non_neg_integer() | nil
  def neighbor_for_action(blank, size, action) when action in 0..3 do
    {row, col} = to_rc(blank, size)

    cond do
      action == 0 and row > 0 -> to_index({row - 1, col}, size)
      action == 1 and row < size - 1 -> to_index({row + 1, col}, size)
      action == 2 and col > 0 -> to_index({row, col - 1}, size)
      action == 3 and col < size - 1 -> to_index({row, col + 1}, size)
      true -> nil
    end
  end

  @doc "Converts an action id into a move tuple `{blank, neighbor}` when legal."
  @spec action_to_move(non_neg_integer(), pos_integer(), action()) ::
          {non_neg_integer(), non_neg_integer()} | nil
  def action_to_move(blank, size, action) do
    case neighbor_for_action(blank, size, action) do
      nil -> nil
      neighbor -> {blank, neighbor}
    end
  end

  defp do_shuffle(tiles, _size, 0, _last_blank), do: tiles

  defp do_shuffle(tiles, size, remaining, last_blank) do
    blank = blank_index(tiles)

    target =
      blank
      |> neighbors(size)
      |> Enum.reject(&(&1 == last_blank))
      |> Enum.random()

    new_tiles = swap(tiles, blank, target)
    do_shuffle(new_tiles, size, remaining - 1, blank)
  end

  defp ensure_solvable_and_unsolved(tiles, size, num_moves) do
    cond do
      num_moves <= 0 ->
        tiles

      not solvable?(tiles, size) ->
        solved(size)
        |> do_shuffle(size, num_moves, -1)
        |> ensure_solvable_and_unsolved(size, num_moves)

      solved?(tiles, size) ->
        do_shuffle(tiles, size, 1, -1)

      true ->
        tiles
    end
  end

  defp count_inversions(tiles) do
    filtered = Enum.reject(tiles, &(&1 == 0))

    filtered
    |> Enum.with_index()
    |> Enum.reduce(0, fn {value, index}, acc ->
      acc + Enum.count(Enum.drop(filtered, index + 1), &(&1 < value))
    end)
  end

  defp blank_row_from_bottom(tiles, size) do
    case blank_index(tiles) do
      nil ->
        nil

      blank ->
        row_from_top = div(blank, size)
        size - row_from_top
    end
  end

  defp maybe_add(list, true, value), do: [value | list]
  defp maybe_add(list, false, _value), do: list
end
