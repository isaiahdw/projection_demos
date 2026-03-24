defmodule ProjectionDemos.Components.PuzzleBoard do
  @moduledoc """
  Live component for the puzzle board display.

  The parent screen pushes raw tile data:

      assign(state, :board, %{tiles: [1, 2, 3, ..., 0]})

  The board's `update/2` derives display data (labels, sprite crop coords)
  from the raw tile values. This keeps display logic out of the screen.
  """
  use ProjectionUI, :live_component

  @size 4

  schema do
    field(:tiles, :list,
      items: :integer,
      default: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 0]
    )

    field(:tile_labels, :list,
      items: :string,
      default: [
        "1",
        "2",
        "3",
        "4",
        "5",
        "6",
        "7",
        "8",
        "9",
        "10",
        "11",
        "12",
        "13",
        "14",
        "15",
        ""
      ]
    )

    field(:tile_crop_x, :list,
      items: :integer,
      default: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    )

    field(:tile_crop_y, :list,
      items: :integer,
      default: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    )

    field(:hint_from, :integer, default: 99)
    field(:hint_to, :integer, default: 99)
  end

  @impl true
  def update(assigns, state) do
    state =
      Enum.reduce(assigns, state, fn
        {:tiles, tiles}, state -> derive_display(state, tiles)
        {:hint_from, v}, state -> assign(state, :hint_from, v)
        {:hint_to, v}, state -> assign(state, :hint_to, v)
        _other, state -> state
      end)

    {:ok, state}
  end

  # Derive labels and sprite crop coordinates from raw tile values.
  defp derive_display(state, tiles) when is_list(tiles) do
    derived =
      Enum.map(tiles, fn
        0 -> {"", 0, 0}
        n -> {Integer.to_string(n), rem(n - 1, @size), div(n - 1, @size)}
      end)

    state
    |> assign(:tiles, tiles)
    |> assign(:tile_labels, Enum.map(derived, &elem(&1, 0)))
    |> assign(:tile_crop_x, Enum.map(derived, &elem(&1, 1)))
    |> assign(:tile_crop_y, Enum.map(derived, &elem(&1, 2)))
  end
end
