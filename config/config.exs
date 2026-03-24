import Config

config :projection,
  otp_app: :projection_demos,
  router_module: ProjectionDemos.Router

config :logger, :default_formatter, metadata: [:sid, :rev, :screen]

config :projection_demos, ProjectionDemos.Puzzle.Solver, backend: :slide16
