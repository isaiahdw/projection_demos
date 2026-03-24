defmodule ProjectionDemos.Screens.Hello do
  use ProjectionUI, :screen

  schema do
    field(:greeting, :string, default: "Hello, Projection!")
  end

  @impl true
  def handle_event(_event, _params, state), do: {:noreply, state}
end
