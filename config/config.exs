import Config

config :projection,
  otp_app: :projection_demos,
  router_module: ProjectionDemos.Router

config :logger, :default_formatter, metadata: [:sid, :rev, :screen]

config :nx, default_backend: EXLA.Backend

config :projection_demos, ProjectionDemos.Puzzle.Policy, path: "priv/puzzle_policy.axon"

config :projection_demos, ProjectionDemos.Puzzle.Solver,
  backend: :auto,
  policy_cnn_path: "priv/policy_cnn.params",
  teacher_opts: [
    timeout_ms: 1_000,
    node_cap: 2_000_000,
    pass_a_timeout_ms: 25,
    pass_a_node_cap: 150_000,
    pass_b_timeout_ms: 1_000,
    pass_b_node_cap: 2_000_000,
    max_depth_cap: 120,
    use_linear_conflict: true,
    check_stride: 256
  ]
