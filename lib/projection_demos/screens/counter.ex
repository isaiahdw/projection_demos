defmodule ProjectionDemos.Screens.Counter do
  use ProjectionUI, :screen

  schema do
    field(:count, :integer, default: 0)
  end

  @impl true
  def handle_event("counter.increment", _params, state) do
    {:noreply, update(state, :count, &(&1 + 1))}
  end

  def handle_event("counter.decrement", _params, state) do
    {:noreply, update(state, :count, &(&1 - 1))}
  end

  def handle_event(_event, _params, state) do
    {:noreply, state}
  end
end
