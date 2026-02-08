defmodule ProjectionDemos.Router do
  use Projection.Router.DSL

  screen_session :main do
    screen("/hello", ProjectionDemos.Screens.Hello, :show, as: :hello)
    screen("/counter", ProjectionDemos.Screens.Counter, :show, as: :counter)
    screen("/puzzle", ProjectionDemos.Screens.Puzzle, :show, as: :puzzle)
  end
end
