defmodule ProjectionDemos.Components.TileCell do
  use ProjectionUI, :component

  schema do
    field(:size, :integer, default: 52)
    field(:gap, :integer, default: 6)
    field(:board_padding, :integer, default: 8)
    field(:border_radius, :integer, default: 6)
    field(:border_width, :integer, default: 1)
    field(:font_size, :integer, default: 16)
    field(:font_weight, :integer, default: 700)
  end
end
