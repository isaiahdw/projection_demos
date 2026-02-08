defmodule ProjectionDemos.Puzzle.Shuffle do
  @moduledoc "Produces solvable shuffled boards by applying random moves from solved state."

  alias ProjectionDemos.Puzzle.Board

  @doc "Returns a shuffled board for the given size."
  def shuffle(size, num_moves \\ nil) do
    num_moves = num_moves || Enum.random(400..800)
    tiles = Board.solved(size)
    do_shuffle(tiles, size, num_moves, -1)
  end

  defp do_shuffle(tiles, _size, 0, _last_blank), do: tiles

  defp do_shuffle(tiles, size, remaining, last_blank) do
    blank = Board.blank_index(tiles)

    target =
      blank
      |> Board.neighbors(size)
      |> Enum.reject(&(&1 == last_blank))
      |> Enum.random()

    new_tiles = Board.swap(tiles, blank, target)
    do_shuffle(new_tiles, size, remaining - 1, blank)
  end
end
