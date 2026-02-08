# Picture Puzzle Plan (Updated)

## Status Snapshot

- `Milestone 1` complete: solver correctness and failure handling are implemented.
- `Milestone 2` complete: `puzzle.tap` is canonical.
- `Milestone 3` complete: auto-solve is step-driven via `puzzle.solve_step` (no server-side auto-advance loop).
- `Milestone 4` complete: hint behavior is now consistent across key events and solver error paths.
- Interactive runtime scaffolding complete: Slint UI shell + ui_host + `ProjectionDemos.Demo.run/0`.
- Test suites currently pass (`mix test`, `cargo test` in `slint/ui_host`).

## Completed Work

### Milestone 1: Solver Correctness (Complete)

- Implemented robust pair setup with BFS over combined pair state.
- Enforced strict error propagation instead of silent partial success.
- Added final solved-state validation in `Solver.plan/2`.
- Added deterministic regression tests for previously failing 3x3 and 5x5 boards.
- Added unsolvable parity test coverage.

Files:
- `lib/projection_demos/puzzle/solver.ex`
- `test/projection_demos/puzzle/solver_test.exs`

### Milestone 2: Event Contract Cleanup (Complete)

- `puzzle.tap` is now the primary tap event.
- Screen tests now target `puzzle.tap` only.

Files:
- `lib/projection_demos/screens/puzzle.ex`
- `test/projection_demos/screens/puzzle_test.exs`

### Milestone 3: Human-Speed Auto-Solve from Current State (Complete)

- `puzzle.solve` plans once from current board state and queues moves.
- `puzzle.solve_step` applies exactly one move per event.
- `:tick` is no longer used to advance auto-solve.
- Added deterministic tests for solve-step progression and no-op behavior when not solving.

Files:
- `lib/projection_demos/screens/puzzle.ex`
- `test/projection_demos/screens/puzzle_test.exs`

### Runtime Scaffolding (Complete)

- Added app-owned Slint shell under `lib/projection_demos/ui`.
- Added routed screen components for `hello`, `counter`, and `puzzle`.
- Added `slint/ui_host` crate so `mix compile` builds/copies `priv/ui_host/ui_host`.
- Added `ProjectionDemos.Demo.run/0` entrypoint for launching the interactive app.

Files:
- `lib/projection_demos/demo.ex`
- `config/config.exs`
- `lib/projection_demos/ui/*`
- `slint/ui_host/*`

### Milestone 4: Hints and UX Consistency (Complete)

- Hint state now clears on `puzzle.stop`.
- Hint markers/text are normalized when `puzzle.hint` runs on solved/error states.
- `puzzle.solve` error and already-solved branches clear stale hints for consistency.
- Added regression tests for stop/error/solved hint edge-cases.

Files:
- `lib/projection_demos/screens/puzzle.ex`
- `test/projection_demos/screens/puzzle_test.exs`

### UI Host Runtime Cleanup (Complete)

- Switched `slint/ui_host` to thin-host layout using `projection_ui_host_runtime::app_main!`.
- Removed app-local transport/patch plumbing (`protocol.rs`, `patch_apply.rs`).
- Switched runtime dependency to the Projection source runtime crate (`../../../projection/slint/ui_host_runtime` from `slint/ui_host`).
- Removed the temporary `slint/ui_host/runtime_support` symlink directory.

Files:
- `slint/ui_host/src/main.rs`
- `slint/ui_host/Cargo.toml`
- `slint/ui_host/.gitignore`

## Remaining Work

### Milestone 5: Schema Decision (`tiles` list vs `tile_0..tile_24`) (Optional)

1. [ ] Confirm whether downstream client/codegen strictly requires per-tile fields.
2. [ ] If required, migrate to `tile_0..tile_24` + helper adapters.
3. [ ] If not required, keep current `:tiles` list schema to avoid churn.

Files (if migration is required):
- `lib/projection_demos/screens/puzzle.ex`
- `test/projection_demos/screens/puzzle_test.exs`

## Notes

- Solver is history-free: input is current `{tiles, size}` only.
- Auto-solve pacing is controlled by how often the UI emits `puzzle.solve_step`.
- No replay-history dependency is used or needed.
