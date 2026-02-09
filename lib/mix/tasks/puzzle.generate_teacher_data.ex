defmodule Mix.Tasks.Puzzle.GenerateTeacherData do
  use Mix.Task

  alias ProjectionDemos.Puzzle.Dataset

  @shortdoc "Generate teacher-labeled 4x4 puzzle data"

  @moduledoc """
  Usage:
    mix puzzle.generate_teacher_data --out priv/teacher_data.term --count 100000

  Options:
    --out PATH
    --count N
    --scramble_min N
    --scramble_max N
    --seed N
    --timeout_ms N
    --node_cap N
    --max_depth_cap N
  """

  @impl true
  def run(args) do
    Mix.Task.run("app.start")
    opts = parse_args!(args)

    Mix.shell().info(
      "Generating teacher data count=#{opts.count} scramble=#{opts.scramble_min}-#{opts.scramble_max} " <>
        "timeout_ms=#{opts.timeout_ms} node_cap=#{opts.node_cap} max_depth_cap=#{opts.max_depth_cap}"
    )

    on_progress = fn progress ->
      Mix.shell().info(
        "progress accepted=#{progress.accepted} attempts=#{progress.attempts} " <>
          "acceptance=#{format_pct(progress.acceptance_rate)} avg_teacher_ms=#{format_ms(progress.avg_teacher_ms)}"
      )
    end

    examples =
      Dataset.generate_examples(opts.count,
        size: 4,
        scramble_min: opts.scramble_min,
        scramble_max: opts.scramble_max,
        seed: opts.seed,
        progress_every: 1_000,
        on_progress: on_progress,
        teacher_opts: [
          timeout_ms: opts.timeout_ms,
          node_cap: opts.node_cap,
          max_depth_cap: opts.max_depth_cap,
          use_linear_conflict: true,
          prefer_no_inverse: true
        ]
      )

    payload = %{
      generated_at_utc: DateTime.utc_now() |> DateTime.to_iso8601(),
      options: opts,
      examples: examples
    }

    File.mkdir_p!(Path.dirname(opts.out))
    File.write!(opts.out, :erlang.term_to_binary(payload))

    Mix.shell().info("Wrote #{length(examples)} examples to #{opts.out}")
  end

  defp parse_args!(args) do
    {opts, _rest, _invalid} =
      OptionParser.parse(args,
        strict: [
          out: :string,
          count: :integer,
          scramble_min: :integer,
          scramble_max: :integer,
          seed: :integer,
          timeout_ms: :integer,
          node_cap: :integer,
          max_depth_cap: :integer
        ]
      )

    %{
      out: opts[:out] || "priv/teacher_data.term",
      count: opts[:count] || 100_000,
      scramble_min: opts[:scramble_min] || 10,
      scramble_max: opts[:scramble_max] || 40,
      seed: opts[:seed] || 0,
      timeout_ms: opts[:timeout_ms] || 75,
      node_cap: opts[:node_cap] || 200_000,
      max_depth_cap: opts[:max_depth_cap] || 40
    }
  end

  defp format_pct(value), do: :erlang.float_to_binary(value * 100.0, decimals: 2) <> "%"
  defp format_ms(value), do: :erlang.float_to_binary(value, decimals: 2)
end
