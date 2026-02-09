defmodule Mix.Tasks.Puzzle.TrainPolicy do
  use Mix.Task

  alias ProjectionDemos.Puzzle.{Board, Dataset, Policy, Solver}

  @shortdoc "Train the 4x4 sliding puzzle policy network"

  @moduledoc """
  Usage:
    mix puzzle.train_policy --out priv/puzzle_policy.axon --samples 200000 --epochs 3

  Options:
    --out PATH
    --samples N
    --epochs N
    --batch N
    --seed N
    --scramble_min N
    --scramble_max N
    --teacher heuristic|solver
  """

  @impl true
  def run(args) do
    Mix.Task.run("app.start")

    opts = parse_args!(args)

    size = 4
    out_path = opts[:out]
    samples = opts[:samples]
    epochs = opts[:epochs]
    batch = opts[:batch]
    seed = opts[:seed]
    scramble_min = opts[:scramble_min]
    scramble_max = opts[:scramble_max]

    Mix.shell().info(
      "Training policy: samples=#{samples} epochs=#{epochs} batch=#{batch} teacher=#{opts[:teacher]}"
    )

    teacher_fun = teacher(opts[:teacher])

    examples =
      Dataset.generate_examples!(
        samples,
        size,
        scramble_min,
        scramble_max,
        teacher_fun,
        seed
      )

    {x_board, y} = to_tensors(examples)
    params0 = Policy.init_params(seed)

    {params, metrics} = train(params0, x_board, y, epochs: epochs, batch: batch)

    Policy.save_params!(params, out_path)
    write_meta!(out_path <> ".json", metrics, opts)

    Mix.shell().info("Saved params to #{out_path}")
  end

  defp parse_args!(args) do
    {opts, _rest, _invalid} =
      OptionParser.parse(args,
        strict: [
          out: :string,
          samples: :integer,
          epochs: :integer,
          batch: :integer,
          seed: :integer,
          scramble_min: :integer,
          scramble_max: :integer,
          teacher: :string
        ]
      )

    teacher =
      case opts[:teacher] do
        nil -> :heuristic
        "heuristic" -> :heuristic
        "solver" -> :solver
        other -> raise ArgumentError, "invalid --teacher value: #{inspect(other)}"
      end

    %{
      out: opts[:out] || "priv/puzzle_policy.axon",
      samples: opts[:samples] || 200_000,
      epochs: opts[:epochs] || 3,
      batch: opts[:batch] || 256,
      seed: opts[:seed] || 0,
      scramble_min: opts[:scramble_min] || 20,
      scramble_max: opts[:scramble_max] || 300,
      teacher: teacher
    }
  end

  defp teacher(:solver), do: teacher_from_solver()
  defp teacher(:heuristic), do: teacher_from_heuristic()

  defp teacher_from_solver do
    fn tiles, size ->
      case Solver.next_step(tiles, size, %{}) do
        {:ok, move, _ctx, _status} ->
          Board.move_to_action(move, size)

        {:done, _ctx, _status} ->
          0

        {:error, _reason, _ctx, _status} ->
          teacher_from_heuristic().(tiles, size)
      end
    end
  end

  defp teacher_from_heuristic do
    fn tiles, size ->
      blank = Board.blank_index(tiles)

      blank
      |> Board.neighbors(size)
      |> Enum.map(fn neighbor ->
        move = {blank, neighbor}
        next_tiles = Board.swap(tiles, blank, neighbor)
        {move, manhattan_sum(next_tiles, size)}
      end)
      |> Enum.sort_by(fn {move, score} -> {score, move} end)
      |> hd()
      |> elem(0)
      |> Board.move_to_action(size)
    end
  end

  defp to_tensors(examples) do
    boards = Enum.map(examples, fn {tiles, _a} -> tiles end)
    labels = Enum.map(examples, fn {_tiles, a} -> a end)

    x_board = Nx.tensor(boards, type: :s64)
    y = Nx.tensor(labels, type: :s64)
    {x_board, y}
  end

  defp train(params0, x_board, y, epochs: epochs, batch: batch) do
    model = Policy.model()
    optimizer = Polaris.Optimizers.adam(learning_rate: 1.0e-3)

    loop =
      model
      |> Axon.Loop.trainer(:categorical_cross_entropy, optimizer)
      |> Axon.Loop.metric(:accuracy)

    data = data_stream(x_board, y, batch)

    state = Axon.Loop.run(loop, data, params0, epochs: epochs)

    {extract_params(state), extract_metrics(state)}
  end

  defp data_stream(x_board, y, batch) do
    n = Nx.axis_size(x_board, 0)
    pos_ids = Policy.position_ids()

    0..(n - 1)
    |> Stream.chunk_every(batch, batch, :discard)
    |> Stream.map(fn idx_list ->
      idx = Nx.tensor(idx_list, type: :s64)
      xb = Nx.take(x_board, idx)
      yb = Nx.take(y, idx)
      b = Nx.axis_size(xb, 0)
      posb = Nx.broadcast(pos_ids, {b, 16})
      {%{"board" => xb, "pos" => posb}, yb}
    end)
  end

  defp extract_params(state) do
    cond do
      is_map(state) and Map.has_key?(state, :params) ->
        state.params

      is_map(state) and Map.has_key?(state, :model_state) and is_map(state.model_state) and
          Map.has_key?(state.model_state, :params) ->
        state.model_state.params

      is_map(state) and Map.has_key?(state, :step_state) and is_map(state.step_state) and
        Map.has_key?(state.step_state, :model_state) and is_map(state.step_state.model_state) and
          Map.has_key?(state.step_state.model_state, :params) ->
        state.step_state.model_state.params

      true ->
        raise "unable to extract trained params from Axon.Loop state: #{inspect(state)}"
    end
  end

  defp extract_metrics(state) when is_map(state) do
    cond do
      Map.has_key?(state, :metrics) ->
        state.metrics

      Map.has_key?(state, :step_state) and is_map(state.step_state) and
          Map.has_key?(state.step_state, :metrics) ->
        state.step_state.metrics

      true ->
        %{}
    end
  end

  defp extract_metrics(_), do: %{}

  defp write_meta!(path, metrics, opts) do
    meta = %{
      metrics: metrics,
      opts: opts,
      saved_at_utc: DateTime.utc_now() |> DateTime.to_iso8601()
    }

    File.mkdir_p!(Path.dirname(path))
    File.write!(path, Jason.encode!(meta, pretty: true))
  end

  defp manhattan_sum(tiles, size) do
    Enum.reduce(0..(size * size - 1), 0, fn pos, acc ->
      tile = Enum.at(tiles, pos)

      if tile == 0 do
        acc
      else
        goal = tile - 1
        {r1, c1} = Board.to_rc(pos, size)
        {r2, c2} = Board.to_rc(goal, size)
        acc + abs(r1 - r2) + abs(c1 - c2)
      end
    end)
  end
end
