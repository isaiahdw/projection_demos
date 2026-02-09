defmodule ProjectionDemos.Screens.Puzzle do
  use ProjectionUI, :screen
  require Logger

  alias ProjectionDemos.Puzzle.Board
  alias ProjectionDemos.Puzzle.Solver
  alias ProjectionDemos.Components.ActionButton, as: ActionButtonComponent
  alias ProjectionDemos.Components.TileCell, as: TileCellComponent
  alias ProjectionDemos.Components.FloatingTile, as: FloatingTileComponent

  @size 4
  @moving_tile_count @size * @size - 1
  @high_score_limit 10
  @clock_modulus_ms 2_000_000_000

  schema do
    field(:tiles, :list,
      items: :integer,
      default: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 0]
    )

    field(:tile_table, :id_table,
      columns: [label: :string, pos: :integer, crop_x: :integer, crop_y: :integer],
      default: %{order: [], by_id: %{}}
    )

    component(:action_button, ActionButtonComponent)
    component(:tile_cell, TileCellComponent)
    component(:floating_tile, FloatingTileComponent)

    field(:moves, :integer, default: 0)
    field(:seconds, :integer, default: 0)
    field(:running, :bool, default: false)
    field(:won, :bool, default: false)
    field(:auto_solving, :bool, default: false)
    field(:auto_step_token, :integer, default: 0)
    field(:step_ms, :integer, default: 100)
    field(:solver_mode, :string, default: "auto")
    field(:status_text, :string, default: "Tap Shuffle to begin")
    field(:solver_status, :string, default: "Solver: idle")
    field(:high_scores, :list, items: :string, default: [])
    field(:hint_text, :string, default: "")
    field(:hint_from, :integer, default: 99)
    field(:hint_to, :integer, default: 99)
    field(:recent_games_data, :list, items: :string, default: [])
    field(:last_second_tick_ms, :integer, default: 0)
    field(:last_auto_step_ms, :integer, default: -1)
    field(:solver_ctx_steps, :integer, default: 0)
    field(:solver_ctx_last_from, :integer, default: -1)
    field(:solver_ctx_last_to, :integer, default: -1)
    field(:solver_task_pending, :bool, default: false)
    field(:solver_task_token, :integer, default: 0)
  end

  @impl true
  def mount(_params, _session, state) do
    now = clock_ms()
    tiles = Board.shuffle(@size)

    state =
      state
      |> put_tiles(tiles)
      |> assign(:moves, 0)
      |> assign(:seconds, 0)
      |> assign(:running, true)
      |> assign(:won, false)
      |> assign(:auto_solving, false)
      |> assign(:status_text, "")
      |> assign(:solver_status, "Solver: idle")
      |> clear_hint()
      |> reset_solver_ctx()
      |> assign(:last_second_tick_ms, now)
      |> assign(:last_auto_step_ms, -1)
      |> assign(:high_scores, format_high_scores(load_recent_games(state)))

    {:ok, state}
  end

  # --- Events ---

  @impl true
  def handle_event("puzzle.shuffle", _params, state) do
    tiles = Board.shuffle(@size)
    now = clock_ms()

    state =
      state
      |> put_tiles(tiles)
      |> assign(:moves, 0)
      |> assign(:seconds, 0)
      |> assign(:last_second_tick_ms, now)
      |> assign(:running, true)
      |> assign(:won, false)
      |> cancel_auto_steps()
      |> reset_solver_ctx()
      |> assign(:status_text, "")
      |> assign(:solver_status, "Solver: idle")
      |> clear_hint()

    {:noreply, state}
  end

  def handle_event("puzzle.reset", _params, state) do
    now = clock_ms()
    tiles = Board.solved(@size)

    state =
      state
      |> put_tiles(tiles)
      |> assign(:moves, 0)
      |> assign(:seconds, 0)
      |> assign(:last_second_tick_ms, now)
      |> assign(:running, false)
      |> assign(:won, true)
      |> cancel_auto_steps()
      |> reset_solver_ctx()
      |> assign(:status_text, "Tap Shuffle to begin")
      |> assign(:solver_status, "Solver: idle")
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
      solver_mode = state.assigns[:solver_mode]
      Logger.info("puzzle.solve strategy=#{solver_mode} size=#{@size} mode=step")

      state =
        state
        |> start_auto_solving()
        |> reset_solver_ctx()
        |> assign(:running, true)
        |> assign(:last_second_tick_ms, clock_ms())
        |> assign(:status_text, "Solving...")
        |> assign(:solver_status, "Solver: planning")
        |> clear_hint()
        |> maybe_start_solver_step_task()

      {:noreply, state}
    end
  end

  def handle_event("puzzle.solve_step", _params, state) do
    if state.assigns[:auto_solving] do
      {:noreply, maybe_start_solver_step_task(state)}
    else
      {:noreply, state}
    end
  end

  def handle_event("puzzle.stop", _params, state) do
    state =
      state
      |> cancel_auto_steps()
      |> reset_solver_ctx()
      |> assign(:running, false)
      |> assign(:status_text, "Paused")
      |> assign(:solver_status, "Solver: paused")
      |> clear_hint()

    {:noreply, state}
  end

  def handle_event("puzzle.hint", _params, state) do
    tiles = get_tiles(state)

    if Board.solved?(tiles, @size) do
      {:noreply, state |> clear_hint() |> assign(:hint_text, "Already solved!")}
    else
      case Solver.next_step(tiles, @size, hint_solver_ctx_seed()) do
        {:ok, {from, to}, _ctx, _status} ->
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
          case fallback_hint_move(tiles) do
            {:ok, tile_pos, blank_pos, tile_id} ->
              state =
                state
                |> assign(:hint_from, tile_pos)
                |> assign(:hint_to, blank_pos)
                |> assign(:hint_text, "Slide tile #{tile_id}")

              {:noreply, state}

            :error ->
              {:noreply, state |> clear_hint() |> assign(:hint_text, "No hint available")}
          end
      end
    end
  end

  def handle_event("puzzle.set_speed", %{"arg" => arg}, state) do
    case Integer.parse(arg) do
      {ms, _} when ms > 0 -> {:noreply, assign(state, :step_ms, ms)}
      _ -> {:noreply, state}
    end
  end

  def handle_event("puzzle.set_solver", %{"arg" => mode}, state) do
    mode = normalize_solver_mode(mode)
    mode_text = Atom.to_string(mode)

    state =
      state
      |> assign(:solver_mode, mode_text)
      |> cancel_auto_steps()
      |> reset_solver_ctx()
      |> assign(:running, if(Board.solved?(get_tiles(state), @size), do: false, else: true))
      |> assign(:status_text, "Solver mode: #{solver_mode_label(mode)}")
      |> assign(:solver_status, "Solver: idle")
      |> clear_hint()

    {:noreply, state}
  end

  def handle_event(_event, _params, state), do: {:noreply, state}

  # --- Tick ---

  @impl true
  def handle_info(:tick, state) do
    state =
      state
      |> maybe_increment_timer()
      |> maybe_auto_step_from_tick()

    {:noreply, state}
  end

  def handle_info({:solver_step_result, task_token, task_tiles, result}, state) do
    # Projection session only forwards :tick to screen handle_info/2.
    # Keep this for test/manual compatibility, but normal runtime flow is synchronous.
    if task_token != state.assigns[:solver_task_token] or get_tiles(state) != task_tiles,
      do: {:noreply, state},
      else: {:noreply, apply_solver_step_result(assign(state, :solver_task_pending, false), task_tiles, result)}
  end

  def handle_info(_msg, state), do: {:noreply, state}

  # --- Private ---

  defp maybe_increment_timer(state) do
    if state.assigns[:running] and not state.assigns[:won] do
      now = clock_ms()
      last = state.assigns[:last_second_tick_ms] || now

      if elapsed_clock_ms(now, last) >= 1000 do
        state
        |> assign(:last_second_tick_ms, now)
        |> update(:seconds, &(&1 + 1))
      else
        state
      end
    else
      state
    end
  end

  defp maybe_auto_step_from_tick(state) do
    if state.assigns[:auto_solving] and auto_step_due?(state) do
      maybe_start_solver_step_task(state)
    else
      state
    end
  end

  defp auto_step_due?(state) do
    interval_ms = auto_step_interval_ms(state.assigns[:step_ms])
    now = clock_ms()
    last = state.assigns[:last_auto_step_ms] || -1

    # Seed from `now - interval` to be due immediately on first step.
    last = if last < 0, do: clock_sub_ms(now, interval_ms), else: last
    elapsed_clock_ms(now, last) >= interval_ms
  end

  defp maybe_start_solver_step_task(state) do
    cond do
      not state.assigns[:auto_solving] ->
        state

      state.assigns[:solver_task_pending] ->
        state

      true ->
        tiles = get_tiles(state)
        ctx = solver_ctx_seed(state)

        result =
          try do
            Solver.next_step(tiles, @size, ctx)
          rescue
            error ->
              Logger.error(
                "puzzle.solve_step crashed error=#{Exception.message(error)}\n" <>
                  Exception.format(:error, error, __STACKTRACE__)
              )

              {:error, :solver_crash, ctx, crash_status(ctx, state.assigns[:solver_mode], error)}
          catch
            kind, reason ->
              Logger.error("puzzle.solve_step crashed kind=#{inspect(kind)} reason=#{inspect(reason)}")
              {:error, :solver_crash, ctx, crash_status(ctx, state.assigns[:solver_mode], reason)}
          end

        state
        |> assign(:last_auto_step_ms, clock_ms())
        |> apply_solver_step_result(tiles, result)
    end
  end

  defp crash_status(ctx, solver_mode, reason) do
    %{
      phase: Map.get(ctx, :phase, :solving),
      intent: %{
        kind: :solve,
        tile_ids: [],
        target_positions: [],
        description: ""
      },
      plan: %{state: :stuck, remaining_moves: nil},
      notes: ["Solver crashed: #{inspect(reason)}"],
      backend: %{name: normalize_solver_mode(solver_mode), meta: %{}}
    }
  end

  defp apply_solver_step_result(state, tiles, result) do
    case result do
      {:ok, {from, to}, next_ctx, status} ->
        blank = Board.blank_index(tiles)
        backend_meta = get_in(status, [:backend, :meta]) || %{}

        Logger.debug(
          "puzzle.solve_step move={#{from},#{to}} blank=#{blank} " <>
            "phase=#{status.phase} intent=#{status.intent.kind} plan_state=#{status.plan.state} " <>
            "steps=#{Map.get(next_ctx, :steps)} " <>
            "best_so_far=#{inspect(Map.get(backend_meta, :best_so_far))} " <>
            "halt_reason=#{inspect(Map.get(backend_meta, :halt_reason))} " <>
            "retries=#{Map.get(backend_meta, :retries)} " <>
            "dynamic_avoid_count=#{Map.get(backend_meta, :dynamic_avoid_count)}"
        )

        if Board.blank_index(tiles) in [from, to] and Board.adjacent?(from, to, @size) do
          new_tiles = Board.swap(tiles, from, to)

          state =
            state
            |> put_tiles(new_tiles)
            |> update(:moves, &(&1 + 1))
            |> sync_solver_ctx(next_ctx)

          if Board.solved?(new_tiles, @size) do
            solved_moves = state.assigns[:moves]
            backend_name = status_backend_name(status)

            state
            |> cancel_auto_steps()
            |> reset_solver_ctx()
            |> assign(:won, true)
            |> assign(:running, false)
            |> assign(:status_text, "Solved in #{solved_moves} #{move_label(solved_moves)}!")
            |> assign(:solver_status, solver_status_line(status))
            |> record_completed_game({:engine, backend_name})
          else
            state
            |> assign(:status_text, status_description(status))
            |> assign(:solver_status, solver_status_line(status))
          end
        else
          state
          |> cancel_auto_steps()
          |> reset_solver_ctx()
          |> assign(:running, true)
          |> assign(:status_text, "Solve interrupted")
          |> assign(:solver_status, "Solver: interrupted")
        end

      {:done, _ctx, status} ->
        Logger.debug("puzzle.solve_step done")

        state
        |> cancel_auto_steps()
        |> reset_solver_ctx()
        |> assign(:running, true)
        |> assign(:status_text, "Done")
        |> assign(:solver_status, solver_status_line(status))

      {:error, reason, _ctx, status} ->
        Logger.debug(
          "puzzle.solve_step error=#{inspect(reason)} mode=#{state.assigns[:solver_mode]} " <>
            "board_hash=#{board_hash(tiles)} board=#{format_board_rows(tiles, @size)} " <>
            "notes=#{inspect(status.notes)}"
        )

        state
        |> cancel_auto_steps()
        |> reset_solver_ctx()
        |> assign(:running, true)
        |> assign(:status_text, solver_error_status(reason, status))
        |> assign(:solver_status, solver_status_line(status))
    end
  end

  defp solver_ctx_seed(state) do
    base = %{
      backend: normalize_solver_mode(state.assigns[:solver_mode]),
      steps: max(state.assigns[:solver_ctx_steps] || 0, 0)
    }

    from = state.assigns[:solver_ctx_last_from] || -1
    to = state.assigns[:solver_ctx_last_to] || -1

    if from >= 0 and to >= 0 do
      Map.put(base, :last_move, {from, to})
    else
      base
    end
  end

  defp hint_solver_ctx_seed do
    %{backend: :slide16}
  end

  defp sync_solver_ctx(state, next_ctx) do
    {last_from, last_to} =
      case Map.get(next_ctx, :last_move) do
        {from, to} when is_integer(from) and is_integer(to) -> {from, to}
        _ -> {-1, -1}
      end

    state
    |> assign(:solver_ctx_steps, max(Map.get(next_ctx, :steps, 0), 0))
    |> assign(:solver_ctx_last_from, last_from)
    |> assign(:solver_ctx_last_to, last_to)
  end

  defp reset_solver_ctx(state) do
    state
    |> assign(:solver_ctx_steps, 0)
    |> assign(:solver_ctx_last_from, -1)
    |> assign(:solver_ctx_last_to, -1)
    |> assign(:solver_task_pending, false)
    |> update(:solver_task_token, &((&1 || 0) + 1))
  end

  defp normalize_solver_mode(mode) when mode in [:auto, :teacher, :policy_cnn, :slide16],
    do: mode

  defp normalize_solver_mode("auto"), do: :auto
  defp normalize_solver_mode("teacher"), do: :teacher
  defp normalize_solver_mode("policy_cnn"), do: :policy_cnn
  defp normalize_solver_mode("slide16"), do: :slide16
  defp normalize_solver_mode(_), do: :auto

  defp solver_mode_label(:auto), do: "Auto"
  defp solver_mode_label(:teacher), do: "Teacher"
  defp solver_mode_label(:policy_cnn), do: "Model"
  defp solver_mode_label(:slide16), do: "Simple"
  defp solver_mode_label(_), do: "Auto"

  defp check_win(state, tiles) do
    if Board.solved?(tiles, @size) do
      solved_moves = state.assigns[:moves]

      state
      |> assign(:won, true)
      |> assign(:running, false)
      |> assign(:status_text, "You win in #{solved_moves} #{move_label(solved_moves)}!")
      |> record_completed_game(:user)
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
        goal_pos = tile_id - 1
        crop_x = rem(goal_pos, @size)
        crop_y = div(goal_pos, @size)

        Map.put(acc, id, %{
          label: id,
          pos: pos,
          crop_x: crop_x,
          crop_y: crop_y
        })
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
        |> reset_solver_ctx()
        |> clear_hint()
        |> check_win(new_tiles)

      {:noreply, state}
    else
      _ -> {:noreply, state}
    end
  end

  defp solver_status_line(status) do
    remaining_moves = get_in(status, [:plan, :remaining_moves])

    suffix =
      if is_integer(remaining_moves) and remaining_moves > 0 do
        " ~#{remaining_moves} moves"
      else
        ""
      end

    "Solver: #{status.phase} / #{status.intent.kind} (#{status.plan.state})#{suffix}"
  end

  defp status_description(status) do
    case status.intent.description do
      description when is_binary(description) and description != "" -> "Solving... #{description}"
      _ -> "Solving..."
    end
  end

  defp fallback_hint_move(tiles) do
    blank = Board.blank_index(tiles)

    case blank do
      nil ->
        :error

      _ ->
        case Board.neighbors(blank, @size) do
          [tile_pos | _] ->
            tile_id = Enum.at(tiles, tile_pos)
            {:ok, tile_pos, blank, tile_id}

          [] ->
            :error
        end
    end
  end

  defp solver_error_status(reason, status) do
    base =
      case reason do
        :stuck -> "Solver got stuck (try reshuffling)"
        :step_resolution_exhausted -> "Solver timed out on this step"
        :policy_not_loaded -> "Model not loaded (check policy params path)"
        :policy_no_legal_move -> "Policy had no valid move"
        :unsupported_size -> "Simple solver supports 4x4 only"
        :unsolvable -> "Board is unsolvable"
        _ -> "No solution found"
      end

    if reason in [
         :policy_no_legal_move,
         :policy_not_loaded,
         :unsupported_size
       ] do
      case status_note(status) do
        nil -> base
        note -> "#{base}: #{note}"
      end
    else
      base
    end
  end

  defp status_note(%{notes: notes}) when is_list(notes) do
    notes
    |> Enum.reverse()
    |> Enum.find(&is_binary/1)
  end

  defp status_note(_), do: nil

  defp record_completed_game(state, solved_by) do
    entry = %{
      solved_by: solved_by,
      moves: max(state.assigns[:moves] || 0, 0),
      seconds: max(state.assigns[:seconds] || 0, 0),
      completed_at_ms: now_ms()
    }

    recent_games =
      [entry | load_recent_games(state)]
      |> Enum.take(@high_score_limit)

    state
    |> assign(:recent_games_data, Enum.map(recent_games, &encode_recent_game/1))
    |> assign(:high_scores, format_high_scores(recent_games))
  end

  defp load_recent_games(state) do
    state.assigns[:recent_games_data]
    |> List.wrap()
    |> Enum.map(&decode_recent_game/1)
    |> Enum.reject(&is_nil/1)
  end

  defp encode_recent_game(game) do
    source =
      case Map.get(game, :solved_by) do
        {:engine, backend} -> "engine:#{backend}"
        :engine -> "engine"
        _ -> "user"
      end

    moves = max(Map.get(game, :moves, 0), 0)
    seconds = max(Map.get(game, :seconds, 0), 0)
    completed_at_ms = max(Map.get(game, :completed_at_ms, 0), 0)
    "#{moves}|#{seconds}|#{completed_at_ms}|#{source}"
  end

  defp decode_recent_game(encoded) when is_binary(encoded) do
    case String.split(encoded, "|", parts: 4) do
      [moves_s, seconds_s, completed_at_ms_s, source] ->
        with {moves, ""} <- Integer.parse(moves_s),
             {seconds, ""} <- Integer.parse(seconds_s),
             {completed_at_ms, ""} <- Integer.parse(completed_at_ms_s) do
          %{
            solved_by: decode_recent_game_source(source),
            moves: max(moves, 0),
            seconds: max(seconds, 0),
            completed_at_ms: max(completed_at_ms, 0)
          }
        else
          _ -> nil
        end

      # Backward compatibility with old `moves|completed_at_ms|source` format.
      [moves_s, completed_at_ms_s, source] ->
        with {moves, ""} <- Integer.parse(moves_s),
             {completed_at_ms, ""} <- Integer.parse(completed_at_ms_s) do
          %{
            solved_by: decode_recent_game_source(source),
            moves: max(moves, 0),
            seconds: nil,
            completed_at_ms: max(completed_at_ms, 0)
          }
        else
          _ -> nil
        end

      _ ->
        nil
    end
  end

  defp decode_recent_game(_), do: nil

  defp decode_recent_game_source("user"), do: :user
  defp decode_recent_game_source("engine"), do: :engine

  defp decode_recent_game_source("engine:" <> backend) do
    {:engine, normalize_solver_mode(backend)}
  end

  defp decode_recent_game_source(_), do: :user

  defp format_high_scores(recent_games) when is_list(recent_games) do
    recent_games
    |> Enum.sort_by(fn game ->
      {Map.get(game, :moves, 0), score_seconds(game), -Map.get(game, :completed_at_ms, 0)}
    end)
    |> Enum.with_index(1)
    |> Enum.map(fn {game, rank} ->
      moves = max(Map.get(game, :moves, 0), 0)
      seconds = Map.get(game, :seconds)
      source = high_score_source(game)
      medal = medal_label(rank)
      prefix = if medal == "", do: "", else: medal <> " "

      "#{rank}. #{prefix}#{moves} #{move_label(moves)} in #{format_elapsed(seconds)} - #{source}"
    end)
  end

  defp score_seconds(game) do
    case Map.get(game, :seconds) do
      seconds when is_integer(seconds) and seconds >= 0 -> seconds
      _ -> 9_999_999
    end
  end

  defp medal_label(1), do: "Gold -"
  defp medal_label(2), do: "Silver -"
  defp medal_label(3), do: "Bronze -"
  defp medal_label(_), do: ""

  defp format_elapsed(seconds) when is_integer(seconds) and seconds >= 0, do: "#{seconds}s"
  defp format_elapsed(_), do: "n/a"

  defp high_score_source(game) do
    case Map.get(game, :solved_by) do
      {:engine, backend} ->
        "Engine (#{solver_mode_label(normalize_solver_mode(backend))})"

      :engine ->
        "Engine"

      _ ->
        "User"
    end
  end

  defp status_backend_name(status) do
    status
    |> get_in([:backend, :name])
    |> normalize_solver_mode()
  end

  defp move_label(1), do: "move"
  defp move_label(_), do: "moves"

  defp start_auto_solving(state) do
    interval_ms = auto_step_interval_ms(state.assigns[:step_ms])
    now = clock_ms()

    state
    |> assign(:auto_solving, true)
    |> assign(:last_auto_step_ms, clock_sub_ms(now, interval_ms))
    |> assign(:solver_task_pending, false)
    |> update(:auto_step_token, &((&1 || 0) + 1))
  end

  defp cancel_auto_steps(state) do
    state
    |> assign(:auto_solving, false)
    |> assign(:last_auto_step_ms, -1)
    |> assign(:solver_task_pending, false)
    |> update(:solver_task_token, &((&1 || 0) + 1))
    |> update(:auto_step_token, &((&1 || 0) + 1))
  end

  defp auto_step_interval_ms(step_ms) when is_integer(step_ms) and step_ms > 0,
    do: max(140, step_ms + 40)

  defp auto_step_interval_ms(_), do: 140

  defp clock_ms do
    System.monotonic_time(:millisecond)
    |> rem(@clock_modulus_ms)
  end

  defp elapsed_clock_ms(now, last) when now >= last, do: now - last

  defp elapsed_clock_ms(now, last) do
    @clock_modulus_ms - last + now
  end

  defp clock_sub_ms(now, delta_ms) when is_integer(delta_ms) and delta_ms >= 0 do
    rem(now - delta_ms + @clock_modulus_ms, @clock_modulus_ms)
  end

  defp board_hash(tiles), do: :erlang.phash2(tiles)

  defp format_board_rows(tiles, size) do
    tiles
    |> Enum.chunk_every(size)
    |> Enum.map_join("|", fn row -> Enum.join(row, ",") end)
  end

  defp now_ms, do: System.system_time(:millisecond)
end
