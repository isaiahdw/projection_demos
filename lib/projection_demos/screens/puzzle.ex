defmodule ProjectionDemos.Screens.Puzzle do
  use ProjectionUI, :screen

  alias ProjectionDemos.Puzzle.Board
  alias ProjectionDemos.Puzzle.Shuffle
  alias ProjectionDemos.Puzzle.Solver
  alias ProjectionDemos.Components.ActionButton, as: ActionButtonComponent
  alias ProjectionDemos.Components.TileCell, as: TileCellComponent
  alias ProjectionDemos.Components.FloatingTile, as: FloatingTileComponent

  @size 5
  @moving_tile_count @size * @size - 1

  schema do
    field(:tiles, :list,
      items: :integer,
      default: [
        1,
        2,
        3,
        4,
        5,
        6,
        7,
        8,
        9,
        10,
        11,
        12,
        13,
        14,
        15,
        16,
        17,
        18,
        19,
        20,
        21,
        22,
        23,
        24,
        0
      ]
    )

    field(:tile_table, :id_table,
      columns: [label: :string, pos: :integer, image_src: :string],
      default: %{order: [], by_id: %{}}
    )

    component(:action_button, ActionButtonComponent)
    component(:tile_cell, TileCellComponent)
    component(:floating_tile, FloatingTileComponent)

    field(:size, :integer, default: 5)
    field(:moves, :integer, default: 0)
    field(:seconds, :integer, default: 0)
    field(:running, :bool, default: false)
    field(:won, :bool, default: false)
    field(:auto_solving, :bool, default: false)
    field(:step_ms, :integer, default: 100)
    field(:status_text, :string, default: "Tap Shuffle to begin")
    field(:hint_text, :string, default: "")
    field(:hint_from, :integer, default: 99)
    field(:hint_to, :integer, default: 99)
  end

  @impl true
  def mount(_params, _session, state) do
    Process.delete(:auto_queue)
    Process.delete(:last_second_tick)
    {:ok, put_tiles(state, get_tiles(state))}
  end

  # --- Events ---

  @impl true
  def handle_event("puzzle.shuffle", _params, state) do
    tiles = Shuffle.shuffle(@size)
    Process.delete(:auto_queue)
    Process.put(:last_second_tick, System.monotonic_time(:millisecond))

    state =
      state
      |> put_tiles(tiles)
      |> assign(:moves, 0)
      |> assign(:seconds, 0)
      |> assign(:running, true)
      |> assign(:won, false)
      |> assign(:auto_solving, false)
      |> assign(:status_text, "")
      |> clear_hint()

    {:noreply, state}
  end

  def handle_event("puzzle.reset", _params, state) do
    Process.delete(:auto_queue)

    state =
      state
      |> put_tiles(Board.solved(@size))
      |> assign(:moves, 0)
      |> assign(:seconds, 0)
      |> assign(:running, false)
      |> assign(:won, false)
      |> assign(:auto_solving, false)
      |> assign(:status_text, "Tap Shuffle to begin")
      |> clear_hint()

    {:noreply, state}
  end

  def handle_event("puzzle.tap", %{"arg" => arg}, state) do
    handle_tap_event(arg, state)
  end

  def handle_event("puzzle.solve", _params, state) do
    tiles = get_tiles(state)

    if Board.solved?(tiles, @size) or state.assigns[:auto_solving] do
      {:noreply, state}
    else
      case Solver.plan(tiles, @size) do
        {:ok, [_ | _] = plan_moves} ->
          Process.put(:auto_queue, plan_moves)

          state =
            state
            |> assign(:auto_solving, true)
            |> assign(:running, false)
            |> assign(:status_text, "Solving... #{length(plan_moves)} moves")
            |> clear_hint()

          {:noreply, state}

        {:ok, []} ->
          {:noreply, state |> assign(:status_text, "Already solved!") |> clear_hint()}

        {:error, _reason} ->
          Process.delete(:auto_queue)
          {:noreply, state |> assign(:status_text, "No solution found") |> clear_hint()}
      end
    end
  end

  def handle_event("puzzle.solve_step", _params, state) do
    if state.assigns[:auto_solving] do
      {:noreply, apply_auto_step(state)}
    else
      {:noreply, state}
    end
  end

  def handle_event("puzzle.stop", _params, state) do
    Process.delete(:auto_queue)

    state =
      state
      |> assign(:auto_solving, false)
      |> assign(:running, true)
      |> assign(:status_text, "Stopped. Keep playing!")
      |> clear_hint()

    {:noreply, state}
  end

  def handle_event("puzzle.hint", _params, state) do
    tiles = get_tiles(state)

    if Board.solved?(tiles, @size) do
      {:noreply, state |> clear_hint() |> assign(:hint_text, "Already solved!")}
    else
      case Solver.plan(tiles, @size) do
        {:ok, [{from, to} | _]} ->
          blank = Board.blank_index(tiles)
          {tile_pos, blank_pos} = if from == blank, do: {to, from}, else: {from, to}
          tile_id = Enum.at(tiles, tile_pos)

          state =
            state
            |> assign(:hint_from, tile_pos)
            |> assign(:hint_to, blank_pos)
            |> assign(:hint_text, "Slide tile #{tile_id}")

          {:noreply, state}

        _ ->
          {:noreply, state |> clear_hint() |> assign(:hint_text, "No hint available")}
      end
    end
  end

  def handle_event("puzzle.set_speed", %{"arg" => arg}, state) do
    case Integer.parse(arg) do
      {ms, _} when ms > 0 -> {:noreply, assign(state, :step_ms, ms)}
      _ -> {:noreply, state}
    end
  end

  def handle_event(_event, _params, state), do: {:noreply, state}

  # --- Tick ---

  @impl true
  def handle_info(:tick, state) do
    {:noreply, maybe_increment_timer(state)}
  end

  def handle_info(_msg, state), do: {:noreply, state}

  # --- Private ---

  defp maybe_increment_timer(state) do
    if state.assigns[:running] and not state.assigns[:won] do
      now = System.monotonic_time(:millisecond)
      last = Process.get(:last_second_tick, now)

      if now - last >= 1000 do
        Process.put(:last_second_tick, now)
        update(state, :seconds, &(&1 + 1))
      else
        state
      end
    else
      state
    end
  end

  defp apply_auto_step(state) do
    case Process.get(:auto_queue, []) do
      [{from, to} | rest] ->
        tiles = get_tiles(state)

        if Board.blank_index(tiles) in [from, to] and Board.adjacent?(from, to, @size) do
          new_tiles = Board.swap(tiles, from, to)
          Process.put(:auto_queue, rest)

          state =
            state
            |> put_tiles(new_tiles)
            |> update(:moves, &(&1 + 1))

          if Board.solved?(new_tiles, @size) do
            Process.delete(:auto_queue)

            state
            |> assign(:auto_solving, false)
            |> assign(:won, true)
            |> assign(:running, false)
            |> assign(:status_text, "Solved!")
          else
            if rest == [] do
              Process.delete(:auto_queue)

              state
              |> assign(:auto_solving, false)
              |> assign(:running, true)
              |> assign(:status_text, "Done")
            else
              assign(state, :status_text, "Solving... #{length(rest)} left")
            end
          end
        else
          Process.delete(:auto_queue)

          state
          |> assign(:auto_solving, false)
          |> assign(:running, true)
          |> assign(:status_text, "Solve interrupted")
        end

      [] ->
        Process.delete(:auto_queue)

        state
        |> assign(:auto_solving, false)
        |> assign(:running, true)
        |> assign(:status_text, "")
    end
  end

  defp check_win(state, tiles) do
    if Board.solved?(tiles, @size) do
      state
      |> assign(:won, true)
      |> assign(:running, false)
      |> assign(:status_text, "You win!")
    else
      state
    end
  end

  defp clear_hint(state) do
    state
    |> assign(:hint_text, "")
    |> assign(:hint_from, 99)
    |> assign(:hint_to, 99)
  end

  defp get_tiles(state) do
    state.assigns[:tiles]
    |> List.wrap()
  end

  defp put_tiles(state, tiles) when is_list(tiles) do
    state
    |> assign(:tiles, tiles)
    |> assign(:tile_table, build_tile_table(tiles))
  end

  defp build_tile_table(tiles) when is_list(tiles) do
    order = Enum.map(1..@moving_tile_count, &Integer.to_string/1)

    by_id =
      Enum.reduce(order, %{}, fn id, acc ->
        tile_id = String.to_integer(id)
        pos = Enum.find_index(tiles, &(&1 == tile_id)) || 99
        Map.put(acc, id, %{label: id, pos: pos, image_src: ""})
      end)

    %{order: order, by_id: by_id}
  end

  defp handle_tap_event(arg, state) do
    with {index, _} <- Integer.parse(arg),
         true <- state.assigns[:running] and not state.assigns[:auto_solving],
         {:ok, new_tiles} <- Board.tap(get_tiles(state), index, @size) do
      state =
        state
        |> put_tiles(new_tiles)
        |> update(:moves, &(&1 + 1))
        |> clear_hint()
        |> check_win(new_tiles)

      {:noreply, state}
    else
      _ -> {:noreply, state}
    end
  end
end
