defmodule ProjectionDemos.Router do
  use Projection.Router

  route(:hello, ProjectionDemos.Screens.Hello)
  route(:counter, ProjectionDemos.Screens.Counter)
  route(:puzzle, ProjectionDemos.Screens.Puzzle)
end
