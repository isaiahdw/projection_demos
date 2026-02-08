auto_ui_disabled? =
  System.get_env("PROJECTION_DEMOS_NO_AUTO_UI") in ["1", "true", "TRUE", "yes", "YES"]

if function_exported?(Mix, :env, 0) and Mix.env() == :dev and not auto_ui_disabled? do
  case ProjectionDemos.Demo.start() do
    {:ok, _pid} ->
      IO.puts("[projection_demos] UI session started (route: puzzle)")

    {:error, {:already_started, _pid}} ->
      :ok

    {:error, reason} ->
      IO.puts("[projection_demos] UI failed to start: #{inspect(reason)}")
  end
end
