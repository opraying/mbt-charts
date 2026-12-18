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
- **Ephemeral workspaces (exception, must expire)**: A non-core workspace is allowed ONLY for an isolated branch override, a custom member subset absent from core, or parallel-session isolation. It MUST be named with task + date (`$HOME/.cache/mbt/workspaces/<task>-<MMDD>` or `scratchpad/<task>-ws-<MMDD>`) and MUST be deleted at task end. Backstop collector: `mbt-workspace ws gc --clean` (default expiry 48h; `core` and `proofs/` are never collected). Unnamed or undated workspaces are garbage by definition.
- **Task-end cleanup contract (proof-only retention)**: A task is NOT done until cleanup runs. Delete every build workspace/directory you created (cache workspaces, trial `*-ws` dirs, in-repo `_build/`, introduced `node_modules/`/`target/`), then run `mbt-workspace ws hygiene --clean`. Retain ONLY acceptance/handoff proof under `scratchpad/proofs/<MMDD>-<task>/`: screenshots of finished pages, trimmed logs for failures/blockers, and a short report — enough for a human to verify the result and continue the work. Limits per proof dir: at most 20 files and 100 MB total (one representative screenshot per page; tail logs and redact secrets). Everything else left in `scratchpad/` becomes garbage. The final reply MUST carry a cleanup line — `Cleanup: deleted <dirs>; proofs retained at <path> (<n> files, <size>)` — no cleanup line means the task is incomplete.

## Development & Release Workflow

- **Daily loop**: Edit -> `moon fmt` -> `moon info` -> `moon check --deny-warn` (`native` + `js`) -> `moon test` (`native` + `js`) -> commit with Conventional Commits.
- **No manual versioning**: Never bump `moon.mod` `version`, tag `v*`, or run `moon publish` manually.
