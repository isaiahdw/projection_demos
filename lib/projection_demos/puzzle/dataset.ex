defmodule ProjectionDemos.Puzzle.Dataset do
  @moduledoc "Dataset generation utilities for policy training."

  alias ProjectionDemos.Puzzle.Board
  alias ProjectionDemos.Puzzle.Engine.Backend.Teacher, as: TeacherBackend

  @default_size 4
  @default_scramble_min 10
  @default_scramble_max 40
  @default_seed 0
  @default_avoid_inverse true
  @default_progress_every 1_000

  @doc """
  Deterministically scrambles from solved state using legal moves only.
  """
  @spec scramble_from_solved(pos_integer(), non_neg_integer(), non_neg_integer()) ::
          list(integer())
  def scramble_from_solved(size, steps, seed \\ @default_seed)
      when is_integer(size) and size > 1 and is_integer(steps) and steps >= 0 do
    rand_state = :rand.seed_s(:exsss, {seed, seed + 1, seed + 2})

    {tiles, _rand_state} =
      scramble_with_state(Board.solved(size), size, steps, nil, true, rand_state)

    tiles
  end

  @doc """
  Generates teacher-labeled examples.

  Returns a list of maps:
  - `%{tiles: tiles, move: move, action: action, meta: teacher_meta}`
  """
  @spec generate_examples(pos_integer(), keyword()) :: [map()]
  def generate_examples(count, opts \\ []) when is_integer(count) and count > 0 do
    size = Keyword.get(opts, :size, @default_size)
    scramble_min = Keyword.get(opts, :scramble_min, @default_scramble_min)
    scramble_max = Keyword.get(opts, :scramble_max, @default_scramble_max)
    seed = Keyword.get(opts, :seed, @default_seed)
    avoid_inverse = Keyword.get(opts, :avoid_inverse, @default_avoid_inverse)
    max_attempts = Keyword.get(opts, :max_attempts, count * 20)
    teacher_opts = Keyword.get(opts, :teacher_opts, [])
    progress_every = Keyword.get(opts, :progress_every, @default_progress_every)
    on_progress = Keyword.get(opts, :on_progress, nil)

    validate_generate_opts!(size, scramble_min, scramble_max, max_attempts, on_progress)

    rand_state = :rand.seed_s(:exsss, {seed, seed + 1, seed + 2})

    do_generate_examples(
      count,
      size,
      scramble_min,
      scramble_max,
      avoid_inverse,
      teacher_opts,
      max_attempts,
      progress_every,
      on_progress,
      rand_state,
      [],
      0,
      0,
      0
    )
    |> Enum.reverse()
  end

  @doc """
  Labels one board with teacher action id.
  """
  @spec teacher_label([integer()], pos_integer(), keyword()) ::
          {:ok, 0..3, map()} | {:error, atom(), map()}
  def teacher_label(tiles, size \\ @default_size, teacher_opts \\ []) do
    case TeacherBackend.next_move(tiles, size, teacher_opts) do
      {:ok, move, meta} -> {:ok, move_to_action(move, size), meta}
      {:error, reason, meta} -> {:error, reason, meta}
    end
  end

  @doc """
  Generates one training batch.

  Returns:
  - `boards`: `{batch, size * size}` int tensor
  - `labels`: `{batch}` int tensor
  - `legal_masks`: `{batch, 4}` uint8 tensor
  """
  @spec generate_batch(pos_integer(), keyword()) :: {Nx.Tensor.t(), Nx.Tensor.t(), Nx.Tensor.t()}
  def generate_batch(batch_size, opts \\ []) when is_integer(batch_size) and batch_size > 0 do
    examples = generate_examples(batch_size, opts)
    to_batch_tensors(examples, Keyword.get(opts, :size, @default_size))
  end

  @doc """
  Same as `generate_batch/2`, but also returns simple generation stats.
  """
  @spec generate_batch_with_stats(pos_integer(), keyword()) ::
          {Nx.Tensor.t(), Nx.Tensor.t(), Nx.Tensor.t(), map()}
  def generate_batch_with_stats(batch_size, opts \\ [])
      when is_integer(batch_size) and batch_size > 0 do
    started_ms = now_ms()
    examples = generate_examples(batch_size, opts)
    {boards, labels, masks} = to_batch_tensors(examples, Keyword.get(opts, :size, @default_size))

    avg_teacher_ms =
      examples
      |> Enum.map(&get_in(&1, [:meta, :elapsed_ms]))
      |> Enum.reject(&is_nil/1)
      |> case do
        [] -> 0.0
        values -> Enum.sum(values) / length(values)
      end

    stats = %{
      accepted: batch_size,
      attempts: batch_size,
      acceptance_rate: 1.0,
      avg_teacher_ms: avg_teacher_ms,
      elapsed_ms: now_ms() - started_ms
    }

    {boards, labels, masks, stats}
  end

  @doc """
  Generates solvable training examples by random-walking from solved state.

  Returns a list of `{tiles, teacher_action}` pairs.
  """
  @spec generate_examples!(
          pos_integer(),
          pos_integer(),
          non_neg_integer(),
          non_neg_integer(),
          (list(integer()), pos_integer() -> non_neg_integer()),
          non_neg_integer()
        ) :: [{list(integer()), non_neg_integer()}]
  def generate_examples!(count, size, scramble_min, scramble_max, teacher_fun, seed \\ 0)
      when is_integer(count) and count > 0 and is_integer(size) and size > 1 and
             is_integer(scramble_min) and is_integer(scramble_max) and scramble_min >= 0 and
             scramble_max >= scramble_min and is_function(teacher_fun, 2) do
    :rand.seed(:exsss, {seed, seed + 1, seed + 2})

    Enum.map(1..count, fn _ ->
      steps = :rand.uniform(scramble_max - scramble_min + 1) + scramble_min - 1
      tiles = scramble(Board.solved(size), size, steps)
      action = teacher_fun.(tiles, size)
      {tiles, action}
    end)
  end

  @doc "Applies `steps` random legal blank moves starting from `tiles`."
  @spec scramble(list(integer()), pos_integer(), non_neg_integer()) :: list(integer())
  def scramble(tiles, size, steps) when is_integer(steps) and steps >= 0 do
    Enum.reduce(1..steps, tiles, fn _, current ->
      blank = Board.blank_index(current)
      neighbors = Board.neighbors(blank, size)
      next_pos = Enum.at(neighbors, :rand.uniform(length(neighbors)) - 1)
      Board.swap(current, blank, next_pos)
    end)
  end

  @doc """
  Converts a blank move to an action id:
  - `0` up
  - `1` down
  - `2` left
  - `3` right
  """
  @spec move_to_action({non_neg_integer(), non_neg_integer()}, pos_integer()) :: 0..3
  def move_to_action(move, size), do: Board.move_to_action(move, size)

  defp do_generate_examples(
         target_count,
         _size,
         _scramble_min,
         _scramble_max,
         _avoid_inverse,
         _teacher_opts,
         _max_attempts,
         _progress_every,
         _on_progress,
         _rand_state,
         acc,
         accepted,
         _attempts,
         _elapsed_sum
       )
       when accepted >= target_count do
    acc
  end

  defp do_generate_examples(
         _target_count,
         _size,
         _scramble_min,
         _scramble_max,
         _avoid_inverse,
         _teacher_opts,
         max_attempts,
         _progress_every,
         _on_progress,
         _rand_state,
         _acc,
         _accepted,
         attempts,
         _elapsed_sum
       )
       when attempts >= max_attempts do
    raise "dataset generation exhausted max_attempts=#{max_attempts}"
  end

  defp do_generate_examples(
         target_count,
         size,
         scramble_min,
         scramble_max,
         avoid_inverse,
         teacher_opts,
         max_attempts,
         progress_every,
         on_progress,
         rand_state,
         acc,
         accepted,
         attempts,
         elapsed_sum
       ) do
    {steps, rand_state} = uniform_range_s(scramble_min, scramble_max, rand_state)

    {tiles, rand_state} =
      scramble_with_state(Board.solved(size), size, steps, nil, avoid_inverse, rand_state)

    attempts = attempts + 1

    case TeacherBackend.next_move(tiles, size, teacher_opts) do
      {:ok, move, meta} ->
        action = move_to_action(move, size)
        example = %{tiles: tiles, move: move, action: action, meta: meta}
        accepted = accepted + 1
        elapsed_sum = elapsed_sum + Map.get(meta, :elapsed_ms, 0)

        maybe_report_progress(on_progress, progress_every, accepted, attempts, elapsed_sum)

        do_generate_examples(
          target_count,
          size,
          scramble_min,
          scramble_max,
          avoid_inverse,
          teacher_opts,
          max_attempts,
          progress_every,
          on_progress,
          rand_state,
          [example | acc],
          accepted,
          attempts,
          elapsed_sum
        )

      {:error, _reason, _meta} ->
        do_generate_examples(
          target_count,
          size,
          scramble_min,
          scramble_max,
          avoid_inverse,
          teacher_opts,
          max_attempts,
          progress_every,
          on_progress,
          rand_state,
          acc,
          accepted,
          attempts,
          elapsed_sum
        )
    end
  end

  defp maybe_report_progress(nil, _progress_every, _accepted, _attempts, _elapsed_sum), do: :ok

  defp maybe_report_progress(on_progress, progress_every, accepted, attempts, elapsed_sum)
       when is_function(on_progress, 1) and progress_every > 0 do
    if rem(accepted, progress_every) == 0 do
      on_progress.(%{
        accepted: accepted,
        attempts: attempts,
        acceptance_rate: accepted / max(attempts, 1),
        avg_teacher_ms: elapsed_sum / max(accepted, 1)
      })
    else
      :ok
    end
  end

  defp uniform_range_s(min, max, rand_state) when min == max, do: {min, rand_state}

  defp uniform_range_s(min, max, rand_state) do
    {value, rand_state} = :rand.uniform_s(max - min + 1, rand_state)
    {value + min - 1, rand_state}
  end

  defp scramble_with_state(tiles, _size, 0, _prev_blank, _avoid_inverse, rand_state),
    do: {tiles, rand_state}

  defp scramble_with_state(tiles, size, steps, prev_blank, avoid_inverse, rand_state) do
    blank = Board.blank_index(tiles)
    neighbors = Board.neighbors(blank, size)

    candidates =
      if avoid_inverse and not is_nil(prev_blank) and length(neighbors) > 1 do
        Enum.reject(neighbors, &(&1 == prev_blank))
      else
        neighbors
      end

    {choice_idx, rand_state} = :rand.uniform_s(length(candidates), rand_state)
    next_blank = Enum.at(candidates, choice_idx - 1)
    next_tiles = Board.swap(tiles, blank, next_blank)

    scramble_with_state(next_tiles, size, steps - 1, blank, avoid_inverse, rand_state)
  end

  defp to_batch_tensors(examples, size) do
    boards = Enum.map(examples, & &1.tiles)
    labels = Enum.map(examples, & &1.action)

    masks =
      Enum.map(examples, fn %{tiles: tiles} ->
        blank = Board.blank_index(tiles)
        Board.legal_action_mask(blank, size)
      end)

    {
      Nx.tensor(boards, type: :s64),
      Nx.tensor(labels, type: :s64),
      Nx.tensor(masks, type: :u8)
    }
  end

  defp validate_generate_opts!(size, scramble_min, scramble_max, max_attempts, on_progress) do
    if size <= 1, do: raise(ArgumentError, "size must be > 1")
    if scramble_min < 0, do: raise(ArgumentError, "scramble_min must be >= 0")

    if scramble_max < scramble_min,
      do: raise(ArgumentError, "scramble_max must be >= scramble_min")

    if max_attempts <= 0, do: raise(ArgumentError, "max_attempts must be > 0")

    cond do
      is_nil(on_progress) -> :ok
      is_function(on_progress, 1) -> :ok
      true -> raise(ArgumentError, "on_progress must be nil or arity-1 function")
    end
  end

  defp now_ms, do: System.monotonic_time(:millisecond)
end
