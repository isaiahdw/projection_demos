defmodule ProjectionDemos.Demo do
  @moduledoc """
  Starts the Projection session for local development.
  """

  @spec start() :: Supervisor.on_start()
  def start do
    Projection.start_session(
      name: ProjectionDemos.ProjectionSupervisor,
      session_name: ProjectionDemos.ProjectionSession,
      host_bridge_name: ProjectionDemos.ProjectionHostBridge,
      router: ProjectionDemos.Router,
      route: "puzzle",
      command: ui_host_command(),
      tick_ms: 100
    )
  end

  @spec run() :: no_return()
  def run do
    case start() do
      {:ok, _supervisor} -> :ok
      {:error, {:already_started, _pid}} -> :ok
      {:error, reason} -> raise "failed to start Projection session: #{inspect(reason)}"
    end

    Process.sleep(:infinity)
  end

  defp ui_host_command do
    suffix = if match?({:win32, _}, :os.type()), do: ".exe", else: ""

    :projection_demos
    |> :code.priv_dir()
    |> to_string()
    |> Path.join("ui_host/ui_host" <> suffix)
  end
end
