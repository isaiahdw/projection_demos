defmodule ProjectionDemosTest do
  use ExUnit.Case

  test "hello screen has greeting default" do
    assert ProjectionDemos.Screens.Hello.schema() == %{greeting: "Hello, Projection!"}
  end

  test "counter screen has count default" do
    assert ProjectionDemos.Screens.Counter.schema() == %{count: 0}
  end

  test "counter increment" do
    state = ProjectionUI.State.new(ProjectionDemos.Screens.Counter.schema())

    {:noreply, state} =
      ProjectionDemos.Screens.Counter.handle_event("counter.increment", %{}, state)

    assert state.assigns.count == 1
  end

  test "counter decrement" do
    state = ProjectionUI.State.new(ProjectionDemos.Screens.Counter.schema())

    {:noreply, state} =
      ProjectionDemos.Screens.Counter.handle_event("counter.decrement", %{}, state)

    assert state.assigns.count == -1
  end

  test "router defines hello and counter routes" do
    assert "hello" in ProjectionDemos.Router.route_names()
    assert "counter" in ProjectionDemos.Router.route_names()
  end
end
