defmodule ProjectionDemos.Puzzle.PolicyCNNTest do
  use ExUnit.Case, async: false

  import ExUnit.CaptureIO

  alias ProjectionDemos.Puzzle.{Board, Dataset}
  alias ProjectionDemos.Puzzle.Engine.Backend.PolicyCnn, as: PolicyCNN

  test "policy cnn predicts logits for a single board" do
    params = PolicyCNN.init_params(0)
    tiles = Board.solved(4)

    assert %Nx.Tensor{} = logits = PolicyCNN.predict_logits(params, tiles, 4)
    assert Nx.shape(logits) == {4}
  end

  test "dataset batch generator returns expected tensor shapes" do
    {boards, labels, masks} =
      Dataset.generate_batch(4,
        size: 4,
        scramble_min: 4,
        scramble_max: 6,
        seed: 123,
        teacher_opts: [timeout_ms: 400, node_cap: 1_000_000, max_depth_cap: 80],
        max_attempts: 500
      )

    assert Nx.shape(boards) == {4, 16}
    assert Nx.shape(labels) == {4}
    assert Nx.shape(masks) == {4, 4}
  end

  test "eval policy task smoke test" do
    params = PolicyCNN.init_params(1)

    params_path =
      Path.join(System.tmp_dir!(), "policy_cnn_test_#{System.unique_integer([:positive])}.params")

    PolicyCNN.save_params!(params, params_path)

    Mix.Task.reenable("puzzle.eval_policy")

    output =
      capture_io(fn ->
        Mix.Tasks.Puzzle.EvalPolicy.run([
          "--params",
          params_path,
          "--count",
          "1",
          "--scramble_min",
          "2",
          "--scramble_max",
          "2",
          "--max_steps",
          "0",
          "--seed",
          "11"
        ])
      end)

    assert output =~ "policy eval:"
    File.rm(params_path)
  end
end
