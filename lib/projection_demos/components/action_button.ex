defmodule ProjectionDemos.Components.ActionButton do
  use ProjectionUI, :component

  schema do
    field(:height, :integer, default: 34)
    field(:border_radius, :integer, default: 6)
    field(:font_size, :integer, default: 12)
    field(:font_weight, :integer, default: 600)
  end
end
