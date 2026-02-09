defmodule Mix.Tasks.Puzzle.TrainPolicyCnn do
  use Mix.Task

  alias ProjectionDemos.Puzzle.Dataset
  alias ProjectionDemos.Puzzle.Engine.Backend.PolicyCnn, as: PolicyCNN

  @shortdoc "Train CNN puzzle policy from IDA* teacher labels"

  @moduledoc """
  Usage:
    mix puzzle.train_policy_cnn --out priv/policy_cnn.params --samples 200000 --epochs 3

  Options:
    --out PATH
    --init_from PATH
    --samples N
    --epochs N
    --batch N
    --seed N
    --scramble_min N
    --scramble_max N
    --curriculum_stages N
    --teacher_timeout_ms N
    --teacher_node_cap N
    --teacher_depth_cap N
    --max_attempts N
    --lr FLOAT
    --log_every N
    --curriculum true|false
    --backend exla
  """

  @impl true
  def run(args) do
    Mix.Task.run("app.start")

    opts = parse_args!(args)
    maybe_configure_backend(opts.backend)

    base_teacher_opts = [
      timeout_ms: opts.teacher_timeout_ms,
      node_cap: opts.teacher_node_cap,
      max_depth_cap: opts.teacher_depth_cap
    ]

    steps_per_epoch = max(div(opts.samples + opts.batch - 1, opts.batch), 1)
    total_steps = steps_per_epoch * opts.epochs

    Mix.shell().info(
      "Training policy CNN: epochs=#{opts.epochs} batch=#{opts.batch} total_steps=#{total_steps}"
    )

    if opts.curriculum do
      Mix.shell().info(
        "curriculum enabled: #{curriculum_label(opts.scramble_min, opts.scramble_max, opts.curriculum_stages)}"
      )
    end

    params0 = initial_params(opts)
    loop = build_loop(opts.lr)

    data =
      batch_stream(total_steps, opts, base_teacher_opts)
      |> Stream.with_index(1)
      |> Stream.map(fn {batch, step} ->
        maybe_log_step(step, opts.log_every, total_steps, steps_per_epoch, opts.epochs)
        batch
      end)

    state = Axon.Loop.run(loop, data, params0, epochs: 1)

    params = extract_params(state)
    metrics = extract_metrics(state)
    param_count = PolicyCNN.param_count(params)

    PolicyCNN.save_params!(params, opts.out)
    write_meta!(opts.out <> ".json", metrics, opts, param_count)

    Mix.shell().info("Saved policy params to #{opts.out} (params=#{param_count})")
  end

  defp build_loop(lr) do
    optimizer = Polaris.Optimizers.adam(learning_rate: lr)

    loss = fn y_true, y_pred ->
      Axon.Losses.categorical_cross_entropy(y_true, y_pred,
        from_logits: true,
        reduction: :mean
      )
    end

    PolicyCNN.model()
    |> Axon.Loop.trainer(loss, optimizer, log: 0)
    |> Axon.Loop.metric(:accuracy)
  end

  defp batch_stream(total_steps, opts, base_teacher_opts) do
    Stream.unfold({0, opts.seed}, fn
      {step, _seed} when step >= total_steps ->
        nil

      {step, seed} ->
        {scramble_min, scramble_max} = schedule_range(step + 1, total_steps, opts)

        teacher_opts =
          Keyword.put(
            base_teacher_opts,
            :max_depth_cap,
            max(opts.teacher_depth_cap, scramble_max + 10)
          )

        {boards, labels, masks, _stats} =
          Dataset.generate_batch_with_stats(opts.batch,
            size: 4,
            seed: seed,
            scramble_min: scramble_min,
            scramble_max: scramble_max,
            teacher_opts: teacher_opts,
            max_attempts: opts.max_attempts
          )

        labels_one_hot = to_one_hot(labels, 4)
        batch = {%{"board" => boards, "legal_mask" => masks}, labels_one_hot}
        {batch, {step + 1, seed + 1}}
    end)
  end

  defp to_one_hot(labels, classes) do
    labels = Nx.as_type(labels, :s64)
    labels = Nx.reshape(labels, {Nx.axis_size(labels, 0), 1})
    class_ids = Nx.iota({1, classes}, type: :s64)
    Nx.equal(labels, class_ids) |> Nx.as_type(:f32)
  end

  defp maybe_log_step(_step, 0, _total_steps, _steps_per_epoch, _epochs), do: :ok

  defp maybe_log_step(step, log_every, total_steps, steps_per_epoch, epochs) do
    if rem(step, log_every) == 0 or step == total_steps do
      epoch = min(div(step - 1, steps_per_epoch) + 1, epochs)
      step_in_epoch = rem(step - 1, steps_per_epoch) + 1

      Mix.shell().info(
        "train epoch #{epoch}/#{epochs} step #{step_in_epoch}/#{steps_per_epoch} global #{step}/#{total_steps}"
      )
    end
  end

  defp schedule_range(
         _step,
         _total_steps,
         %{curriculum: false, scramble_min: min, scramble_max: scramble_max}
       ),
       do: {min, scramble_max}

  defp schedule_range(step, total_steps, %{
         scramble_min: min,
         scramble_max: scramble_max,
         curriculum_stages: stage_count
       }) do
    ranges = curriculum_ranges(min, scramble_max, stage_count)
    stages = length(ranges)
    idx = min(div((step - 1) * stages, max(total_steps, 1)), stages - 1)
    Enum.at(ranges, idx, List.last(ranges))
  end

  defp curriculum_label(min, scramble_max, stage_count) do
    ranges = curriculum_ranges(min, scramble_max, stage_count)

    case ranges do
      [{only_min, only_max}] ->
        "single-stage depth #{only_min}..#{only_max}"

      _ ->
        ranges
        |> Enum.map_join(" -> ", fn {low, high} -> "#{low}..#{high}" end)
        |> then(&"stages: #{&1}")
    end
  end

  defp curriculum_ranges(min, scramble_max, stage_count) do
    range = scramble_max - min
    stage_count = max(stage_count, 1)

    cond do
      range <= 1 ->
        [{min, scramble_max}]

      true ->
        # Gradual overlapping windows that move deeper through training.
        0..(stage_count - 1)
        |> Enum.map(fn stage ->
          low = min + floor_div(range * stage, stage_count + 1)
          high = min + floor_div(range * (stage + 2), stage_count + 1)
          {low, min(high, scramble_max)}
        end)
        |> Enum.map(fn {low, high} -> {low, min(scramble_max, max(low + 1, high))} end)
        |> Enum.uniq()
        |> ensure_last_stage_max(scramble_max)
    end
  end

  defp ensure_last_stage_max([], scramble_max), do: [{scramble_max, scramble_max}]

  defp ensure_last_stage_max(ranges, scramble_max) do
    {last_low, _last_high} = List.last(ranges)
    List.replace_at(ranges, length(ranges) - 1, {last_low, scramble_max})
  end

  defp floor_div(numerator, denominator) do
    div(numerator, max(denominator, 1))
  end

  defp parse_args!(args) do
    args = normalize_flag_names(args)

    {opts, _rest, invalid} =
      OptionParser.parse(args,
        strict: [
          out: :string,
          samples: :integer,
          epochs: :integer,
          batch: :integer,
          seed: :integer,
          scramble_min: :integer,
          scramble_max: :integer,
          curriculum_stages: :integer,
          teacher_timeout_ms: :integer,
          teacher_node_cap: :integer,
          teacher_depth_cap: :integer,
          max_attempts: :integer,
          lr: :float,
          log_every: :integer,
          curriculum: :string,
          init_from: :string,
          backend: :string
        ]
      )

    if invalid != [] do
      raise ArgumentError, "invalid options: #{inspect(invalid)}"
    end

    backend =
      case opts[:backend] do
        nil -> :exla
        "exla" -> :exla
        "nx" -> raise ArgumentError, "--backend nx is disabled; EXLA is required"
        other -> raise ArgumentError, "invalid --backend value: #{inspect(other)}"
      end

    %{
      out: opts[:out] || "priv/policy_cnn.params",
      init_from: opts[:init_from],
      samples: opts[:samples] || 200_000,
      epochs: opts[:epochs] || 3,
      batch: opts[:batch] || 128,
      seed: opts[:seed] || 0,
      scramble_min: opts[:scramble_min] || 10,
      scramble_max: opts[:scramble_max] || 30,
      curriculum_stages: opts[:curriculum_stages] || 6,
      teacher_timeout_ms: opts[:teacher_timeout_ms] || 75,
      teacher_node_cap: opts[:teacher_node_cap] || 300_000,
      teacher_depth_cap: opts[:teacher_depth_cap] || 40,
      max_attempts: opts[:max_attempts] || 10_000,
      lr: opts[:lr] || 1.0e-4,
      log_every: opts[:log_every] || 50,
      curriculum: parse_bool_opt(opts[:curriculum], true),
      backend: backend
    }
  end

  defp initial_params(%{init_from: path}) when is_binary(path) do
    Mix.shell().info("loading initial params from #{path}")
    PolicyCNN.load_params!(path)
  rescue
    error ->
      raise "failed to load --init_from #{path}: #{Exception.message(error)}"
  end

  defp initial_params(opts), do: PolicyCNN.init_params(opts.seed)

  defp maybe_configure_backend(:exla) do
    if Code.ensure_loaded?(EXLA.Backend) do
      Nx.global_default_backend(EXLA.Backend)
    else
      raise "EXLA.Backend is not available. Install/compile EXLA before training."
    end
  end

  defp extract_params(state) do
    cond do
      match?(%Axon.ModelState{}, state) ->
        Axon.ModelState.trainable_parameters(state)

      is_map(state) and Map.has_key?(state, :params) ->
        state.params

      is_map(state) and Map.has_key?(state, :model_state) and
          match?(%Axon.ModelState{}, state.model_state) ->
        Axon.ModelState.trainable_parameters(state.model_state)

      is_map(state) and Map.has_key?(state, :model_state) and is_map(state.model_state) and
          Map.has_key?(state.model_state, :params) ->
        state.model_state.params

      is_map(state) and Map.has_key?(state, :step_state) and is_map(state.step_state) and
        Map.has_key?(state.step_state, :model_state) and
          match?(%Axon.ModelState{}, state.step_state.model_state) ->
        Axon.ModelState.trainable_parameters(state.step_state.model_state)

      is_map(state) and Map.has_key?(state, :step_state) and is_map(state.step_state) and
        Map.has_key?(state.step_state, :model_state) and
        is_map(state.step_state.model_state) and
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

  defp write_meta!(path, metrics, opts, param_count) do
    meta = %{
      metrics: metrics,
      opts: opts,
      param_count: param_count,
      saved_at_utc: DateTime.utc_now() |> DateTime.to_iso8601()
    }

    File.mkdir_p!(Path.dirname(path))
    File.write!(path, Jason.encode!(meta, pretty: true))
  end

  defp normalize_flag_names(args) do
    Enum.map(args, fn
      "--" <> rest -> "--" <> String.replace(rest, "_", "-")
      other -> other
    end)
  end

  defp parse_bool_opt(nil, default), do: default
  defp parse_bool_opt(value, _default) when value in [true, "true", "1", "yes", "on"], do: true
  defp parse_bool_opt(value, _default) when value in [false, "false", "0", "no", "off"], do: false

  defp parse_bool_opt(value, _default),
    do: raise(ArgumentError, "invalid boolean value: #{inspect(value)}")
end
