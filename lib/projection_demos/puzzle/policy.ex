defmodule ProjectionDemos.Puzzle.Policy do
  @moduledoc """
  Puzzle policy runtime and model definition.

  Runtime supports both:
  - Axon params artifacts (`.axon` / `.params`) for learned policies.
  - Small term-based policy stubs (`:heuristic`, `:constant`, `:linear`) used in tests/dev.
  """

  alias ProjectionDemos.Puzzle.Board
  require Logger

  @cache_key {__MODULE__, :state}
  @default_model_path "priv/puzzle_policy.axon"
  @legacy_model_path "priv/puzzle_policy.term"

  @tile_vocab 16
  @pos_vocab 16
  @d_tile 16
  @d_pos 8

  @doc "Builds the Axon model used for policy learning and inference."
  def model do
    board = Axon.input("board", shape: {nil, 16}, type: :s64)
    pos = Axon.input("pos", shape: {nil, 16}, type: :s64)

    tile_emb = Axon.embedding(board, @tile_vocab, @d_tile, name: "tile_emb")
    pos_emb = Axon.embedding(pos, @pos_vocab, @d_pos, name: "pos_emb")

    Axon.concatenate([tile_emb, pos_emb], axis: -1)
    |> Axon.flatten()
    |> Axon.dense(256, activation: :relu)
    |> Axon.dense(128, activation: :relu)
    |> Axon.dense(4, name: "logits")
  end

  @doc "Initializes model params using the given RNG seed."
  def init_params(rng_seed \\ 0) do
    {init_fn, _predict_fn} = Axon.build(model(), seed: rng_seed)
    init_fn.(init_template(), Axon.ModelState.empty())
  end

  @doc "Saves params to `path` as an Erlang term binary."
  def save_params!(params, path) when is_binary(path) do
    File.mkdir_p!(Path.dirname(path))
    File.write!(path, :erlang.term_to_binary(params))
  end

  @doc "Loads params from `path` as an Erlang term binary."
  def load_params!(path) when is_binary(path) do
    path |> File.read!() |> :erlang.binary_to_term()
  end

  @doc "Returns static position ids `[0..15]` as `{16}` tensor."
  def position_ids, do: Nx.iota({16}, type: :s64)

  defp init_template do
    %{
      "board" => Nx.template({1, 16}, :s64),
      "pos" => Nx.template({1, 16}, :s64)
    }
  end

  @doc "Runs Axon inference with explicit params and returns logits tensor `{4}`."
  def predict_logits(params, tiles, size, ctx \\ %{})

  def predict_logits(params, tiles, size, _ctx) when size == 4 and is_list(tiles) do
    board = Nx.tensor(tiles, type: :s64) |> Nx.reshape({1, 16})
    pos = position_ids() |> Nx.reshape({1, 16})

    inputs = %{"board" => board, "pos" => pos}
    logits = Axon.predict(model(), params, inputs)
    Nx.squeeze(logits, axes: [0])
  end

  def predict_logits(_params, _tiles, _size, _ctx), do: {:error, :unsupported_size}

  @doc "Loads and caches a policy artifact. Raises if loading fails."
  def load!(path) when is_binary(path) do
    case load(path) do
      {:ok, state} -> state
      {:error, reason} -> raise "failed to load policy from #{path}: #{inspect(reason)}"
    end
  end

  @doc "Loads and caches a policy artifact."
  def load(path) when is_binary(path) do
    case load_state_from_path(path) do
      {:ok, state} ->
        Logger.info("puzzle.policy_loaded kind=#{state.kind} path=#{path}")
        :persistent_term.put(@cache_key, state)
        {:ok, state}

      {:error, _} = err ->
        err
    end
  end

  @doc "Returns cached policy, loading from configured/default paths on first use."
  def get do
    case :persistent_term.get(@cache_key, :unset) do
      :unset ->
        case configured_model_path() do
          {:configured, path} ->
            load(path)

          :default ->
            case load(@default_model_path) do
              {:ok, state} -> {:ok, state}
              {:error, :enoent} -> load(@legacy_model_path)
              {:error, _} = err -> err
            end
        end

      state ->
        {:ok, state}
    end
  end

  @doc "Clears cached policy."
  def clear_cache do
    :persistent_term.erase(@cache_key)
    :ok
  end

  @doc "Test helper to inject a policy state directly."
  def put_policy_for_test(state) do
    :ok = validate_policy_state(state)
    :persistent_term.put(@cache_key, state)
    :ok
  end

  @doc "Predicts 4 logits for actions [up, down, left, right]."
  def predict(tiles, size, ctx) when is_list(tiles) and is_integer(size) do
    with {:ok, state} <- get() do
      predict_from_state(state, tiles, size, ctx)
    else
      {:error, :enoent} -> {:error, :policy_not_loaded}
      {:error, _} -> {:error, :policy_not_loaded}
    end
  end

  defp predict_from_state(%{kind: :axon, params: params}, tiles, size, ctx) do
    case predict_logits(params, tiles, size, ctx) do
      %Nx.Tensor{} = logits -> {:ok, Nx.to_flat_list(logits)}
      {:error, _} = err -> err
    end
  end

  defp predict_from_state(%{kind: :constant, logits: logits}, _tiles, _size, _ctx) do
    normalize_logits(logits)
  end

  defp predict_from_state(%{kind: :linear, weights: weights, bias: bias}, tiles, size, ctx) do
    with {:ok, features} <- encode_features(tiles, size, ctx),
         :ok <- validate_linear_shapes(weights, bias, length(features)) do
      logits =
        Enum.zip(weights, bias)
        |> Enum.map(fn {row, b} -> dot(row, features) + b end)

      normalize_logits(logits)
    else
      {:error, _} = err -> err
    end
  end

  defp predict_from_state(%{kind: :heuristic}, tiles, size, ctx) do
    blank = Board.blank_index(tiles)

    if is_nil(blank) do
      {:error, :invalid_board}
    else
      {goal_r, goal_c} = {size - 1, size - 1}
      target_pos = heuristic_target_position(ctx)

      logits =
        Enum.map(0..3, fn action ->
          case neighbor_for_action(blank, size, action) do
            nil ->
              -1.0e6

            neighbor ->
              {nr, nc} = Board.to_rc(neighbor, size)
              blank_score = -(abs(nr - goal_r) + abs(nc - goal_c))

              target_score =
                case target_pos do
                  nil ->
                    0.0

                  target ->
                    {tr, tc} = Board.to_rc(target, size)
                    -0.4 * (abs(nr - tr) + abs(nc - tc))
                end

              dir_bias =
                case action do
                  0 -> -0.03
                  1 -> 0.03
                  2 -> -0.01
                  3 -> 0.01
                end

              blank_score + target_score + dir_bias
          end
        end)

      normalize_logits(logits)
    end
  end

  defp predict_from_state(_state, _tiles, _size, _ctx), do: {:error, :invalid_policy_state}

  defp load_state_from_path(path) do
    ext = Path.extname(path)

    cond do
      ext in [".axon", ".params"] ->
        with {:ok, bin} <- File.read(path),
             {:ok, params} <- safe_binary_to_term(bin) do
          {:ok, %{kind: :axon, params: params}}
        end

      true ->
        with {:ok, bin} <- File.read(path),
             {:ok, state} <- safe_binary_to_term(bin),
             :ok <- validate_policy_state(state) do
          {:ok, state}
        end
    end
  end

  defp configured_model_path do
    case Application.get_env(:projection_demos, __MODULE__, []) do
      opts when is_list(opts) ->
        case Keyword.get(opts, :path) do
          path when is_binary(path) -> {:configured, path}
          _ -> :default
        end

      %{path: path} when is_binary(path) ->
        {:configured, path}

      _ ->
        :default
    end
  end

  defp safe_binary_to_term(bin) when is_binary(bin) do
    try do
      {:ok, :erlang.binary_to_term(bin)}
    rescue
      ArgumentError -> {:error, :invalid_policy_artifact}
    end
  end

  defp validate_policy_state(%{kind: :axon, params: _params}), do: :ok

  defp validate_policy_state(%{kind: :constant, logits: logits}) when is_list(logits) do
    if length(logits) == 4, do: :ok, else: {:error, :invalid_policy_state}
  end

  defp validate_policy_state(%{kind: :linear, weights: weights, bias: bias})
       when is_list(weights) and is_list(bias) do
    if length(weights) == 4 and length(bias) == 4, do: :ok, else: {:error, :invalid_policy_state}
  end

  defp validate_policy_state(%{kind: :heuristic}), do: :ok
  defp validate_policy_state(_), do: {:error, :invalid_policy_state}

  defp normalize_logits(logits) when is_list(logits) and length(logits) == 4 do
    if Enum.all?(logits, &is_number/1) do
      {:ok, Enum.map(logits, &(&1 * 1.0))}
    else
      {:error, :invalid_logits}
    end
  end

  defp normalize_logits(_), do: {:error, :invalid_logits}

  defp encode_features(tiles, size, ctx) do
    max_tile = max(size * size - 1, 1)

    board_feats = Enum.map(tiles, &(&1 / max_tile))

    phase_feats =
      case Map.get(ctx, :phase) do
        :rows -> [1.0, 0.0, 0.0, 0.0]
        :cols -> [0.0, 1.0, 0.0, 0.0]
        :final -> [0.0, 0.0, 1.0, 0.0]
        :done -> [0.0, 0.0, 0.0, 1.0]
        _ -> [0.0, 0.0, 0.0, 0.0]
      end

    row = Map.get(ctx, :row, 0) / max(size - 1, 1)
    col = Map.get(ctx, :col, 0) / max(size - 1, 1)

    {:ok, board_feats ++ phase_feats ++ [row, col]}
  end

  defp validate_linear_shapes(weights, bias, feature_count) do
    cond do
      length(weights) != 4 or length(bias) != 4 ->
        {:error, :invalid_policy_state}

      Enum.any?(weights, &(not is_list(&1) or length(&1) != feature_count)) ->
        {:error, :invalid_policy_state}

      Enum.any?(weights, fn row -> Enum.any?(row, &(not is_number(&1))) end) ->
        {:error, :invalid_policy_state}

      Enum.any?(bias, &(not is_number(&1))) ->
        {:error, :invalid_policy_state}

      true ->
        :ok
    end
  end

  defp dot(a, b) do
    a
    |> Enum.zip(b)
    |> Enum.reduce(0.0, fn {x, y}, acc -> acc + x * y end)
  end

  defp heuristic_target_position(%{intent: %{target_positions: [target | _]}})
       when is_integer(target),
       do: target

  defp heuristic_target_position(_), do: nil

  defp neighbor_for_action(blank, size, action) do
    {row, col} = Board.to_rc(blank, size)

    case action do
      0 -> if(row > 0, do: blank - size)
      1 -> if(row < size - 1, do: blank + size)
      2 -> if(col > 0, do: blank - 1)
      3 -> if(col < size - 1, do: blank + 1)
      _ -> nil
    end
  end
end
