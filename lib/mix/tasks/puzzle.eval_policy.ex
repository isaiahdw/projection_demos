defmodule Mix.Tasks.Puzzle.EvalPolicy do
  use Mix.Task

  alias ProjectionDemos.Puzzle.{Board, Dataset}
  alias ProjectionDemos.Puzzle.Engine.Backend.PolicyCnn, as: PolicyCNN

  @shortdoc "Evaluate policy-only rollout success rate on 4x4 scrambles"

  @moduledoc """
  Usage:
    mix puzzle.eval_policy --params priv/policy_cnn.params --count 200

  Options:
    --params PATH
    --count N
    --seed N
    --scramble_min N
    --scramble_max N
    --max_steps N
    --loop_window N
    --backend exla
  """

  @impl true
  def run(args) do
    Mix.Task.run("app.start")
    opts = parse_args!(args)
    maybe_configure_backend(opts.backend)

    params = PolicyCNN.load_params!(opts.params)

    Mix.shell().info(
      "loaded policy params=#{opts.params} param_count=#{PolicyCNN.param_count(params)} backend=#{opts.backend}"
    )

    {scrambles, _rand_state} = generate_scramble_depths(opts)

    results =
      scrambles
      |> Enum.with_index()
      |> Enum.map(fn {steps, idx} ->
        tiles = Dataset.scramble_from_solved(4, steps, opts.seed + idx * 9_973)
        rollout(params, tiles, opts.max_steps, opts.loop_window)
      end)

    summarize(results, opts)
  end

  defp rollout(params, tiles, max_steps, loop_window) do
    do_rollout(params, tiles, max_steps, loop_window, 0, [])
  end

  defp do_rollout(params, tiles, max_steps, loop_window, steps, recent) do
    cond do
      Board.solved?(tiles, 4) ->
        {:ok, steps}

      steps >= max_steps ->
        {:error, :step_cap, steps}

      true ->
        blank = Board.blank_index(tiles)
        mask = Board.legal_action_mask(blank, 4)
        logits = PolicyCNN.predict_logits(params, tiles, 4)

        case PolicyCNN.choose_action(logits, mask) do
          {:ok, _action, ranked} ->
            case choose_non_repeating_move(blank, tiles, ranked, recent) do
              {:ok, next_tiles, digest} ->
                next_recent = [digest | recent] |> Enum.take(loop_window)
                do_rollout(params, next_tiles, max_steps, loop_window, steps + 1, next_recent)

              {:error, :loop_detected} ->
                {:error, :loop_detected, steps}

              {:error, :no_legal_action} ->
                {:error, :no_legal_action, steps}
            end

          {:error, :no_legal_action, _ranked} ->
            {:error, :no_legal_action, steps}
        end
    end
  end

  defp choose_non_repeating_move(blank, tiles, ranked, recent) do
    result =
      Enum.reduce_while(ranked, %{saw_legal: false, saw_repeat: false}, fn {action, _score},
                                                                           acc ->
        case Board.action_to_move(blank, 4, action) do
          {from, to} ->
            next_tiles = Board.swap(tiles, from, to)
            digest = :erlang.phash2(next_tiles)
            acc = %{acc | saw_legal: true}

            if digest in recent do
              {:cont, %{acc | saw_repeat: true}}
            else
              {:halt, {:ok, next_tiles, digest}}
            end

          nil ->
            {:cont, acc}
        end
      end)

    case result do
      {:ok, _next_tiles, _digest} = ok ->
        ok

      %{saw_legal: true, saw_repeat: true} ->
        {:error, :loop_detected}

      _ ->
        {:error, :no_legal_action}
    end
  end

  defp summarize(results, opts) do
    total = length(results)
    successes = Enum.count(results, &match?({:ok, _}, &1))
    success_rate = successes / max(total, 1)

    avg_steps_success =
      results
      |> Enum.filter(&match?({:ok, _}, &1))
      |> Enum.map(fn {:ok, steps} -> steps end)
      |> case do
        [] -> 0.0
        values -> Enum.sum(values) / length(values)
      end

    failures =
      Enum.reduce(results, %{}, fn
        {:error, reason, _steps}, acc -> Map.update(acc, reason, 1, &(&1 + 1))
        _ok, acc -> acc
      end)

    Mix.shell().info(
      "policy eval: count=#{total} success=#{successes} rate=#{format_pct(success_rate)}"
    )

    Mix.shell().info("avg steps (successes): #{Float.round(avg_steps_success, 2)}")
    Mix.shell().info("failure reasons: #{inspect(failures)}")

    %{opts: opts, total: total, success_rate: success_rate, failures: failures}
  end

  defp generate_scramble_depths(opts) do
    rand_state = :rand.seed_s(:exsss, {opts.seed, opts.seed + 1, opts.seed + 2})

    Enum.map_reduce(1..opts.count, rand_state, fn _, state ->
      {depth, next_state} = uniform_range_s(opts.scramble_min, opts.scramble_max, state)
      {depth, next_state}
    end)
  end

  defp uniform_range_s(min, max, rand_state) when min == max, do: {min, rand_state}

  defp uniform_range_s(min, max, rand_state) do
    {value, next_state} = :rand.uniform_s(max - min + 1, rand_state)
    {value + min - 1, next_state}
  end

  defp parse_args!(args) do
    args = normalize_flag_names(args)

    {opts, _rest, invalid} =
      OptionParser.parse(args,
        strict: [
          params: :string,
          count: :integer,
          seed: :integer,
          scramble_min: :integer,
          scramble_max: :integer,
          max_steps: :integer,
          loop_window: :integer,
          backend: :string
        ]
      )

    if invalid != [] do
      raise ArgumentError, "invalid options: #{inspect(invalid)}"
    end

    scramble_min = opts[:scramble_min] || 10
    scramble_max = opts[:scramble_max] || 30

    if scramble_max < scramble_min do
      raise ArgumentError, "--scramble_max must be >= --scramble_min"
    end

    backend =
      case opts[:backend] do
        nil -> :exla
        "exla" -> :exla
        "nx" -> raise ArgumentError, "--backend nx is disabled; EXLA is required"
        other -> raise ArgumentError, "invalid --backend value: #{inspect(other)}"
      end

    %{
      params: opts[:params] || "priv/policy_cnn.params",
      count: opts[:count] || 200,
      seed: opts[:seed] || 0,
      scramble_min: scramble_min,
      scramble_max: scramble_max,
      max_steps: opts[:max_steps] || 5_000,
      loop_window: opts[:loop_window] || 40,
      backend: backend
    }
  end

  defp maybe_configure_backend(:exla) do
    if Code.ensure_loaded?(EXLA.Backend) do
      Nx.global_default_backend(EXLA.Backend)
    else
      raise "EXLA.Backend is not available. Install/compile EXLA before evaluation."
    end
  end

  defp format_pct(value), do: "#{Float.round(value * 100.0, 2)}%"

  defp normalize_flag_names(args) do
    Enum.map(args, fn
      "--" <> rest -> "--" <> String.replace(rest, "_", "-")
      other -> other
    end)
  end
end
