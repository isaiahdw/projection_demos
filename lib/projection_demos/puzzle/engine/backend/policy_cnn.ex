defmodule ProjectionDemos.Puzzle.Engine.Backend.PolicyCnn do
  @moduledoc false

  alias ProjectionDemos.Puzzle.Board

  @policy_cache_key {__MODULE__, :policy_cnn_params}
  @default_policy_cnn_params_path "priv/policy_cnn.params"
  @config_owner ProjectionDemos.Puzzle.Solver

  @spec choose_move(list(non_neg_integer()), pos_integer()) ::
          {:ok, {non_neg_integer(), non_neg_integer()}, map(), list(String.t())}
          | {:error, atom(), map(), list(String.t())}
  def choose_move(tiles, size) do
    with {:ok, params} <- policy_cnn_params(),
         {:ok, logits_list} <- policy_logits_list(params, tiles, size),
         {:ok, blank} <- fetch_blank(tiles) do
      probs = softmax(logits_list)

      {candidates, rejected} =
        Enum.reduce(0..3, {[], []}, fn action, {acc, rej} ->
          case evaluate_policy_action(action, blank, size, logits_list) do
            {:ok, candidate} -> {[candidate | acc], rej}
            {:reject, reason} -> {acc, [{action, reason} | rej]}
          end
        end)

      choose_policy_candidate(candidates, rejected, logits_list, probs)
    else
      {:error, :policy_not_loaded} ->
        {:error, :policy_not_loaded, %{}, ["Model params are not loaded."]}

      {:error, :invalid_logits} ->
        {:error, :policy_no_legal_move, %{}, ["Model produced invalid logits."]}

      {:error, :invalid_board} ->
        {:error, :policy_no_legal_move, %{}, ["Board has no blank tile."]}

      {:error, reason} ->
        {:error, :policy_no_legal_move, %{}, ["Model inference failed: #{inspect(reason)}"]}
    end
  end

  @spec clear_cache() :: :ok
  def clear_cache do
    :persistent_term.erase(@policy_cache_key)
    :ok
  end

  defp choose_policy_candidate(candidates, rejected, logits_list, probs) do
    rejected = Enum.reverse(rejected)

    case candidates do
      [] ->
        meta = %{
          logits: logits_list,
          probs: probs,
          chosen: nil,
          rejected: rejected
        }

        notes = [
          "Policy top actions: [#{format_top_actions(logits_list, probs)}]",
          "Rejected actions: #{format_rejected(rejected)}"
        ]

        {:error, :policy_no_legal_move, meta, Enum.reject(notes, &is_nil/1)}

      _ ->
        chosen = Enum.max_by(candidates, fn c -> {c.score, -c.action} end)

        chosen_note =
          "Chosen action: #{action_name(chosen.action)} -> move #{format_move(chosen.move)}"

        notes = [
          "Policy top actions: [#{format_top_actions(logits_list, probs)}]",
          chosen_note,
          "Rejected actions: #{format_rejected(rejected)}"
        ]

        meta = %{
          logits: logits_list,
          probs: probs,
          chosen: %{
            action: chosen.action,
            move: chosen.move,
            score: chosen.score
          },
          rejected: rejected
        }

        {:ok, chosen.move, meta, Enum.reject(notes, &is_nil/1)}
    end
  end

  defp evaluate_policy_action(action, blank, size, logits_list) do
    case Board.neighbor_for_action(blank, size, action) do
      nil ->
        {:reject, :illegal}

      neighbor ->
        {:ok,
         %{
           action: action,
           move: {blank, neighbor},
           score: Enum.at(logits_list, action)
         }}
    end
  end

  defp policy_cnn_params do
    case :persistent_term.get(@policy_cache_key, :unset) do
      :unset ->
        path = policy_cnn_params_path()

        if File.exists?(path) do
          params = load_params!(path)
          :persistent_term.put(@policy_cache_key, params)
          {:ok, params}
        else
          {:error, :policy_not_loaded}
        end

      params ->
        {:ok, params}
    end
  rescue
    _ -> {:error, :policy_not_loaded}
  end

  defp policy_cnn_params_path do
    case Application.get_env(:projection_demos, @config_owner, []) do
      opts when is_list(opts) ->
        Keyword.get(opts, :policy_cnn_path, @default_policy_cnn_params_path)

      _ ->
        @default_policy_cnn_params_path
    end
  end

  defp policy_logits_list(params, tiles, size) do
    case predict_logits(params, tiles, size) do
      {:error, _} -> {:error, :invalid_logits}
      logits -> logits_to_list(logits)
    end
  end

  defp logits_to_list(logits) when is_list(logits) and length(logits) == 4 do
    if Enum.all?(logits, &is_number/1),
      do: {:ok, Enum.map(logits, &(&1 * 1.0))},
      else: {:error, :invalid_logits}
  end

  defp logits_to_list(logits) do
    if Code.ensure_loaded?(Nx) and function_exported?(Nx, :to_flat_list, 1) do
      values = Nx.to_flat_list(logits)

      if length(values) == 4 and Enum.all?(values, &is_number/1) do
        {:ok, Enum.map(values, &(&1 * 1.0))}
      else
        {:error, :invalid_logits}
      end
    else
      {:error, :invalid_logits}
    end
  rescue
    _ -> {:error, :invalid_logits}
  end

  defp fetch_blank(tiles) do
    case Board.blank_index(tiles) do
      nil -> {:error, :invalid_board}
      blank -> {:ok, blank}
    end
  end

  defp softmax(logits) do
    max_logit = Enum.max(logits)
    exps = Enum.map(logits, &:math.exp(&1 - max_logit))
    sum = Enum.sum(exps)

    if sum == 0.0, do: [0.25, 0.25, 0.25, 0.25], else: Enum.map(exps, &(&1 / sum))
  end

  defp format_top_actions(logits, probs) do
    logits
    |> Enum.with_index()
    |> Enum.sort_by(fn {logit, idx} -> {-logit, idx} end)
    |> Enum.map(fn {_logit, idx} -> "#{action_name(idx)}=#{format_prob(Enum.at(probs, idx))}" end)
    |> Enum.join(", ")
  end

  defp format_rejected([]), do: "none"

  defp format_rejected(rejected) do
    Enum.map_join(rejected, ", ", fn {action, reason} ->
      "#{action_name(action)}(#{reason})"
    end)
  end

  defp action_name(0), do: "UP"
  defp action_name(1), do: "DOWN"
  defp action_name(2), do: "LEFT"
  defp action_name(3), do: "RIGHT"
  defp action_name(_), do: "UNKNOWN"

  defp format_prob(v) when is_number(v), do: :erlang.float_to_binary(v * 1.0, decimals: 3)

  defp format_move({from, to}), do: "{#{from},#{to}}"

  import Nx.Defn

  @size 4
  @board_len 16
  @tile_vocab 16
  @embed_dim 64

  @doc "Builds the Axon CNN model."
  def model do
    board = Axon.input("board", shape: {nil, @board_len})
    legal_mask = Axon.input("legal_mask", shape: {nil, 4})

    logits =
      board
      |> Axon.embedding(@tile_vocab, @embed_dim, name: "tile_embedding")
      |> Axon.reshape({:batch, @size, @size, @embed_dim})
      |> conv3x3(128, "stem")
      |> Axon.relu()
      |> then(fn x ->
        x
        |> residual_stack(10, 128, 128, "s128")
        |> residual_block(128, 192, "s192_transition")
        |> residual_stack(2, 192, 192, "s192")
      end)
      |> Axon.global_avg_pool()
      |> Axon.flatten()
      |> Axon.dense(256, activation: :relu, name: "head_dense")
      |> Axon.dense(4, name: "head_logits")

    Axon.layer(&apply_legal_mask/3, [logits, legal_mask], name: "legal_mask_logits")
  end

  @doc "Initializes model params with a deterministic seed."
  def init_params(seed \\ 0) do
    {init_fn, _predict_fn} = Axon.build(model(), seed: seed)
    init_fn.(init_template(), Axon.ModelState.empty())
  end

  @doc "Saves params to disk."
  def save_params!(params, path) when is_binary(path) do
    params = materialize_binary_tensors!(params, :save)
    File.mkdir_p!(Path.dirname(path))
    File.write!(path, :erlang.term_to_binary(params))
  end

  @doc "Loads params from disk."
  def load_params!(path) when is_binary(path) do
    path
    |> File.read!()
    |> :erlang.binary_to_term()
    |> materialize_binary_tensors!(:load)
  end

  @doc "Predicts logits `{4}` for a single board."
  def predict_logits(params, tiles, size \\ @size)

  def predict_logits(params, tiles, size) when is_list(tiles) and size == @size do
    board = Nx.tensor(tiles, type: :s64) |> Nx.reshape({1, @board_len})
    mask = legal_action_mask(tiles, size) |> Nx.tensor(type: :u8) |> Nx.reshape({1, 4})
    logits = predict_batch_logits(params, board, mask)
    Nx.squeeze(logits, axes: [0])
  end

  def predict_logits(_params, _tiles, _size), do: {:error, :unsupported_size}

  @doc "Predicts logits `{batch, 4}` for batched boards `{batch, 16}`."
  def predict_batch_logits(params, %Nx.Tensor{} = boards, %Nx.Tensor{} = legal_masks) do
    Axon.predict(model(), params, %{
      "board" => Nx.as_type(boards, :s64),
      "legal_mask" => Nx.as_type(legal_masks, :u8)
    })
  end

  def predict_batch_logits(params, %Nx.Tensor{} = boards) do
    legal_masks = infer_legal_masks(boards)
    predict_batch_logits(params, boards, legal_masks)
  end

  @doc "Returns legal action mask `[up, down, left, right]` for tiles."
  @spec legal_action_mask([integer()], pos_integer()) :: [0 | 1]
  def legal_action_mask(tiles, size \\ @size) do
    case Board.blank_index(tiles) do
      nil -> [0, 0, 0, 0]
      blank -> Board.legal_action_mask(blank, size)
    end
  end

  @doc """
  Chooses best legal action from logits and mask.

  Returns `{:ok, action, ranked}` or `{:error, :no_legal_action, ranked}`.
  """
  @spec choose_action(Nx.Tensor.t() | [number()], [0 | 1]) ::
          {:ok, Board.action(), [{Board.action(), float()}]}
          | {:error, :no_legal_action, [{Board.action(), float()}]}
  def choose_action(logits, mask) when is_list(mask) and length(mask) == 4 do
    logits_list =
      case logits do
        %Nx.Tensor{} -> Nx.to_flat_list(logits)
        list when is_list(list) -> list
      end

    ranked =
      logits_list
      |> Enum.with_index()
      |> Enum.map(fn {score, action} -> {action, score * 1.0} end)
      |> Enum.sort_by(fn {action, score} -> {-score, action} end)

    case Enum.find(ranked, fn {action, _score} -> Enum.at(mask, action) == 1 end) do
      {action, _score} -> {:ok, action, ranked}
      nil -> {:error, :no_legal_action, ranked}
    end
  end

  @doc "Applies a large negative value to illegal action logits."
  def masked_logits(logits, mask) when is_list(mask) and length(mask) == 4 do
    mask_t = Nx.tensor(mask, type: :u8)
    neg = Nx.broadcast(-1.0e9, logits)
    Nx.select(mask_t, logits, neg)
  end

  @doc "Counts total scalar parameters in a params tree."
  def param_count(params) do
    params
    |> collect_tensors([])
    |> Enum.reduce(0, fn tensor, acc -> acc + Nx.size(tensor) end)
  end

  defp init_template do
    %{
      "board" => Nx.template({1, @board_len}, :s64),
      "legal_mask" => Nx.template({1, 4}, :u8)
    }
  end

  defnp apply_legal_mask(logits, legal_mask, _opts \\ []) do
    mask = Nx.greater(Nx.as_type(legal_mask, :f32), 0.0)
    Nx.select(mask, logits, Nx.broadcast(-1.0e9, logits))
  end

  defp infer_legal_masks(%Nx.Tensor{} = boards) do
    boards
    |> Nx.to_flat_list()
    |> Enum.chunk_every(@board_len)
    |> Enum.map(&legal_action_mask(&1, @size))
    |> Nx.tensor(type: :u8)
  end

  defp residual_stack(x, count, in_channels, out_channels, name) when count > 0 do
    Enum.reduce(1..count, x, fn idx, acc ->
      block_name = "#{name}_#{idx}"
      input_channels = if idx == 1, do: in_channels, else: out_channels
      residual_block(acc, input_channels, out_channels, block_name)
    end)
  end

  defp residual_block(x, in_channels, out_channels, name) do
    y =
      x
      |> conv3x3(out_channels, "#{name}_conv1")
      |> Axon.relu()
      |> conv3x3(out_channels, "#{name}_conv2")

    shortcut =
      if in_channels == out_channels do
        x
      else
        Axon.conv(x, out_channels,
          kernel_size: {1, 1},
          padding: :same,
          use_bias: false,
          name: "#{name}_proj"
        )
      end

    Axon.add(y, shortcut) |> Axon.relu()
  end

  defp conv3x3(x, out_channels, name) do
    Axon.conv(x, out_channels,
      kernel_size: {3, 3},
      padding: :same,
      use_bias: false,
      name: name
    )
  end

  defp collect_tensors(%Nx.Tensor{} = tensor, acc), do: [tensor | acc]

  defp collect_tensors(%{__struct__: _} = struct, acc) do
    struct
    |> Map.from_struct()
    |> Enum.reduce(acc, fn {_k, v}, inner -> collect_tensors(v, inner) end)
  end

  defp collect_tensors(map, acc) when is_map(map) do
    Enum.reduce(map, acc, fn {_k, v}, inner -> collect_tensors(v, inner) end)
  end

  defp collect_tensors(list, acc) when is_list(list) do
    Enum.reduce(list, acc, fn v, inner -> collect_tensors(v, inner) end)
  end

  defp collect_tensors(tuple, acc) when is_tuple(tuple) do
    tuple
    |> Tuple.to_list()
    |> Enum.reduce(acc, fn v, inner -> collect_tensors(v, inner) end)
  end

  defp collect_tensors(_other, acc), do: acc

  defp materialize_binary_tensors!(term, mode) do
    do_materialize_binary_tensors(term)
  rescue
    error in ArgumentError ->
      mode_text =
        case mode do
          :save -> "while saving"
          :load -> "while loading"
          _ -> "while handling"
        end

      raise ArgumentError,
            "policy params include non-portable EXLA device buffers #{mode_text}. " <>
              "Re-train/re-save with the current code using EXLA. " <>
              "Original error: #{Exception.message(error)}"
  end

  defp do_materialize_binary_tensors(%Nx.Tensor{} = tensor) do
    Nx.backend_transfer(tensor, Nx.BinaryBackend)
  end

  defp do_materialize_binary_tensors(%{__struct__: mod} = struct) do
    struct
    |> Map.from_struct()
    |> Map.new(fn {k, v} -> {k, do_materialize_binary_tensors(v)} end)
    |> then(&struct(mod, &1))
  end

  defp do_materialize_binary_tensors(map) when is_map(map) do
    Map.new(map, fn {k, v} -> {k, do_materialize_binary_tensors(v)} end)
  end

  defp do_materialize_binary_tensors(list) when is_list(list) do
    Enum.map(list, &do_materialize_binary_tensors/1)
  end

  defp do_materialize_binary_tensors(tuple) when is_tuple(tuple) do
    tuple
    |> Tuple.to_list()
    |> Enum.map(&do_materialize_binary_tensors/1)
    |> List.to_tuple()
  end

  defp do_materialize_binary_tensors(other), do: other
end
