# `telemetryd` Architecture Pack — Agent Operating Contract

## 1. Authority Order

No downstream edit, fixture, or generated file may silently redefine an upstream schema:

```text
1. telemetryd upstream repo (schema/config.schema.json + proto/telemetry/v1/daemon.proto)
   + agy-admin-golang Weaver V2 registry (schema/semconv/model/telemetry_daemon.yaml)
2. Projected *_gen.cue files (config_gen.cue, semconv_gen.cue) via cargo +nightly -Zscript
3. dotfiles/.admin/contracts/telemetry/ policy narrowing (#PolicyConfig + properties.cue)
4. Positive and negative CUE fixtures (just vet)
5. dotfiles/.admin/contracts/projector/main.cue (just build / just check / just deploy)
6. Live runtime observation (telemetryd gRPC + OTLP -> weaver registry live-check)
```

## 2. Hard Invariants

1. **External repo boundary:** Keep all Rust source, `Cargo.toml`, and `.proto` definitions in the standalone `telemetryd` repository. Never commit Rust daemon source into `dotfiles`.
2. **Zero compositor lock-in:** Never add `pinnacle-api`, `pinnacle-api-defs`, `xkbcommon`, or compositor-specific config fields to `telemetryd` or `.admin/contracts/telemetry/`. `compositor` stays an optional neutral enum (`none | hyprland | pinnacle | generic`).
3. **Pure-Rust static `musl`:** Keep `x86_64-unknown-linux-musl` and `aarch64-unknown-linux-musl` builds free of OpenSSL, `libvirt-sys`, and `pyo3`. Use `tonic 0.13.1` + `prost 0.13.5` + `rustls` (when TLS is enabled). Keep any optional NVIDIA NVML feature off by default.
4. **Read-only observer:** `telemetryd` never mutates `~/.gemini/antigravity-cli/settings.json`, Git worktrees, or host configs. `TriggerCheck` accepts only allowlisted probe IDs (never raw shell commands).
5. **Redaction & bounded cardinality:** `agyMonitor.captureRawPrompts` is permanently `false`. Never place `agy.conversation.id`, PIDs, file paths, or process argv in metric attributes; expose volatile diagnostics only through on-demand gRPC RPCs.
6. **Input open / Output closed:** Deserialize projected `#PolicyConfig` JSON with `#[serde(deny_unknown_fields)]` and enforce `schemaVersion` at startup. Keep external parsers (QMP JSON, `/proc`/`/sys`, `agy` NDJSON) open to unknown fields.
7. **Runtime-mutated keys preserved:** Always exclude `trustedWorkspaces` from `agy` live settings drift checks (matching `.admin/contracts/agy/check_live.py`).

## 3. Swarm Execution Rules (Aligned to `dotfiles/.admin/contracts/agy/swarm/profile.cue`)

- `maxConcurrentWritersPerWorktree: 1`
- `dryRunDefault: true`, `promotionDefault: "hold"` (never run `just deploy` automatically)
- Never edit `*_gen.cue` by hand—regenerate via `scripts/weaver_resolve_and_check.rs` or schema import.
- Keep `.config/pinnacle-desktop`, `.passage`, `.mullvad-browser/native-messaging-hosts`, and `fish_variables` untouched.

## 4. Required Verification Gates Before Handoff

1. `cue fmt --check` and `cue vet -c` on `.admin/contracts/telemetry/` and `fixtures/positive`.
2. Confirm every directory under `fixtures/negative/*/` fails `cue vet -c`.
3. Run `just tree` and `just check` in `dotfiles`.
4. Run `cargo +nightly -Zscript scripts/weaver_resolve_and_check.rs` in `agy-admin-golang` when `telemetry_daemon.yaml` changes.
5. Run `just telemetry-check` against loopback `weaver registry live-check` when testing a live `telemetryd` build.
