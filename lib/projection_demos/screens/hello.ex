defmodule ProjectionDemos.Screens.Hello do
  use ProjectionUI, :screen

  schema do
    field(:greeting, :string, default: "Hello, Projection!")
  end
end
