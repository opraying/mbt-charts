# `opraying/charts` — Consumer Guide

## Architecture

`opraying/charts` splits pure HDB1 chart math/engines (`ChartsCore`, zero `@Ui`) from declarative `ViewNode` and `FeaturePlugin` UI components (`ChartsUi`, zero `ui-host`/`ui-native`, automatic `resize_enabled` + `KitEnv` theme linkage).

## Packages

- `opraying/charts/ChartsCore` (`native+js`)
- `opraying/charts/ChartsUi` (`native+js`)

## Common Usage Patterns

- Register `charts:*` components across Route 0 / Mode 1-3 via `@ChartsUi.charts_plugin()`.
- Pass `explicit theme?` or wrap with a `KitEnvRef` provider so `ChartTheme::from_design` tracks light/dark scheme changes automatically.
- Headless batch building (`render_bars`, `render_heatmap`, `ChartEngine::plot_batch`) uses `@ChartsCore` directly with no UI runtime.

## Consumer Invariants & Pitfalls

- `ChartsCore` and `ChartsUi` carry zero OS FFI or `opraying/ui-host` dependencies; attach `ChartsUi` views onto any `ui:custom:canvas`-compatible host.
