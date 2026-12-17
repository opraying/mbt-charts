# charts (`mbt-charts`)

Module `opraying/charts` (`supported_targets = "native+js"`): portable zero-FFI chart computation engines (`ChartsCore`) and declarative ViewNode / `FeaturePlugin` UI components (`ChartsUi`) built on `opraying/ui-core` and `opraying/ui-kit`.

## Layout

| Path              | Role                                                                                   |
| ----------------- | -------------------------------------------------------------------------------------- |
| `ChartsCore/`     | Zero-`@Ui` chart engines, scales, downsampling, M4 pyramid store, HDB1 plot/overlay/bar/heatmap/items/tooltip renderers |
| `ChartsUi/`       | Declarative `ui:custom:canvas` ViewNodes (`resize_enabled` + `KitEnv` theme linkage) & `charts_plugin()` |
| `examples/playground/` | Dev-only playground module (`opraying/charts-playground`, excluded from publish via `/examples/`) |
| `scripts/`        | `ci.sh` check and test runner for `native` and `js`                                    |

## Invariants

- **Zero OS FFI / host-engine imports**: Must NOT import `ui-host`, `ui-native`, `o11y`, `motion`, or any OS FFI (`objc2`, `jni`, `win32`, `linux`, `js`, `webgpu`, `webaudio`, `hermes`).
- **Declarative resize & theme**: Never depend on `UiHostSession` or `after_flush` hooks; use `resize_enabled=true` + `"resize"` events and `KitEnv` (`kit_env_slot`) with optional `theme?` override.
- **Single-process checking & loop bans**: Run whole-module `moon check --deny-warn` and `moon test` on `native` and `js`.
- **No machine-local paths**: Never hardcode `/Users/...`.

## Forced Recipes

| #  | Situation          | Command (from repo root) | Forbidden substitutes |
| -- | ------------------ | ------------------------ | --------------------- |
| R3 | Whole-module check | `moon check --deny-warn --target native ChartsCore ChartsUi` and `--target js ChartsCore ChartsUi` | per-package loop |
| R4 | Unit tests         | `moon test --target native ChartsCore ChartsUi` and `--target js ChartsCore ChartsUi` | skipping `js` target |
| R6 | Full CI gate       | `./scripts/ci.sh` | running `ci.sh` per save |

## Guardrails

- Keep `ChartsCore` strictly free of `@Ui` so headless workers/CLI can render offscreen HDB1 batches cleanly.
- Exclude `/cmd/` in `.moonignore`.

## Workspace & Temporary Files

- **Shared workspace**: Build/test via `source "$HOME/.cache/mbt/workspaces/core/env.sh"`. Never leave in-repo `_build/` or `.mooncakes/`.
- **Temp files (`scratchpad/`)**: Put temporary files/logs inside `scratchpad/` (gitignored & `.moonignore`d).

## Development & Release Workflow

- **Daily loop**: Edit -> `moon fmt` -> `moon info` -> `moon check --deny-warn` (`native` + `js`) -> `moon test` (`native` + `js`) -> commit with Conventional Commits.
- **No manual versioning**: Never bump `moon.mod` `version`, tag `v*`, or run `moon publish` manually.
