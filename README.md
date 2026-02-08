# ProjectionDemos

Projection demo app with `hello`, `counter`, and `puzzle` screens.

## Run Tests

```bash
mix test
```

## Run Interactive UI

The UI host is built from `slint/ui_host` and started by `ProjectionDemos.Demo`.

```bash
mix deps.get
mix compile
mix run -e "ProjectionDemos.Demo.run()"
```

This launches the native Slint window and starts on the `puzzle` route.

### IEx Auto-Start

`iex -S mix` now auto-starts the UI session in `dev` via `.iex.exs`.

Disable auto-start when needed:

```bash
PROJECTION_DEMOS_NO_AUTO_UI=1 iex -S mix
```

## Notes

- Puzzle taps use `puzzle.tap` (legacy `puzzle.tap_cell` support has been removed).
- Auto-solve stepping is driven by `puzzle.solve_step`.
