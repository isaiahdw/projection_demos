defmodule ProjectionDemos.Puzzle.Scoring do
  @moduledoc false

  @high_score_limit 10

  @doc """
  Records a completed game and returns updated score data.

  Returns `%{recent_games_data: [String.t()], high_scores: [String.t()]}`.
  """
  def record(recent_games_data, solved_by: solved_by, moves: moves, seconds: seconds) do
    entry = %{
      solved_by: solved_by,
      moves: max(moves || 0, 0),
      seconds: max(seconds || 0, 0),
      completed_at_ms: System.system_time(:millisecond)
    }

    recent_games =
      [entry | decode_all(recent_games_data)]
      |> Enum.take(@high_score_limit)

    %{
      recent_games_data: Enum.map(recent_games, &encode/1),
      high_scores: format_rankings(recent_games)
    }
  end

  @doc """
  Formats high scores from raw encoded game data.
  """
  def format_rankings_from_data(recent_games_data) do
    recent_games_data
    |> decode_all()
    |> format_rankings()
  end

  def format_rankings(recent_games) when is_list(recent_games) do
    recent_games
    |> Enum.sort_by(fn game ->
      {Map.get(game, :moves, 0), sort_seconds(game), -Map.get(game, :completed_at_ms, 0)}
    end)
    |> Enum.with_index(1)
    |> Enum.map(fn {game, rank} ->
      moves = max(Map.get(game, :moves, 0), 0)
      seconds = Map.get(game, :seconds)
      source = source_label(game)
      medal = medal_label(rank)
      prefix = if medal == "", do: "", else: medal <> " "

      "#{rank}. #{prefix}#{moves} #{move_label(moves)} in #{format_elapsed(seconds)} - #{source}"
    end)
  end

  def decode_all(data) do
    data
    |> List.wrap()
    |> Enum.map(&decode/1)
    |> Enum.reject(&is_nil/1)
  end

  # --- Encoding ---

  defp encode(game) do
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

  # --- Decoding ---

  defp decode(encoded) when is_binary(encoded) do
    case String.split(encoded, "|", parts: 4) do
      [moves_s, seconds_s, completed_at_ms_s, source] ->
        with {moves, ""} <- Integer.parse(moves_s),
             {seconds, ""} <- Integer.parse(seconds_s),
             {completed_at_ms, ""} <- Integer.parse(completed_at_ms_s) do
          %{
            solved_by: decode_source(source),
            moves: max(moves, 0),
            seconds: max(seconds, 0),
            completed_at_ms: max(completed_at_ms, 0)
          }
        else
          _ -> nil
        end

      _ ->
        nil
    end
  end

  defp decode(_), do: nil

  defp decode_source("user"), do: :user
  defp decode_source("engine"), do: :engine
  defp decode_source("engine:" <> backend), do: {:engine, String.to_existing_atom(backend)}
  defp decode_source(_), do: :user

  # --- Formatting helpers ---

  defp sort_seconds(game) do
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

  defp move_label(1), do: "move"
  defp move_label(_), do: "moves"

  defp source_label(game) do
    case Map.get(game, :solved_by) do
      {:engine, backend} -> "Engine (#{solver_mode_label(backend)})"
      :engine -> "Engine"
      _ -> "User"
    end
  end

  defp solver_mode_label(:slide16), do: "Simple"
  defp solver_mode_label(_), do: "Simple"
end
