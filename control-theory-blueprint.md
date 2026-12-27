# Systems Engineering & Control Theory Blueprint: `telemetryd` + Live `agy` Monitoring (v0.1.0)

**Baseline:**
- `agy-admin-golang/control-theory-blueprint.md` **v0.0.2** (`contracts/registry.cue` v0.0.5, `cuelang.org/go v0.18.1`, RFC 3502 `cargo +nightly -Zscript`)
- `dotfiles/.admin/contracts/projector/main.cue` (CUE projector replacing chezmoi)
- Standalone external Rust daemon repo (`telemetryd`, `edition = "2024"`, `tonic 0.13.1`, `prost 0.13.5`, static `musl`, zero compositor lock-in)

## 1. Closed-Loop Cascade Architecture

`telemetryd` operates as the **dedicated Plant Observer & Local State Estimator** inside the two-timescale cascade control system:

- **Outer Loop (Design-Time / Schema Governance):** External `telemetryd` repo emits `config.schema.json` (`config_gen.cue`) and `agy-admin-golang` compiles Weaver V2 (`semconv/model/telemetry_daemon.yaml`) via `cargo +nightly -Zscript scripts/weaver_resolve_and_check.rs` into `semconv_gen.cue` + Rust enums. `dotfiles/.admin/contracts/telemetry/` vendors both generated schemas, narrows them via `#PolicyConfig`, vets positive/negative fixtures, and projects per-host JSON configs.
- **Inner Loop (Online Observation & Interlock):** `telemetryd` reads its projected JSON config into `#[serde(deny_unknown_fields)]` structs, observes host `/proc`/`/sys`/QMP + live `agy` state (`settings.json` drift, process health, redacted NDJSON/hooks), emits bounded OTLP telemetry (verified by `weaver registry live-check`), and serves a local/mTLS gRPC API consumed by `agy-admin-golang/pkg/guard`.

```mermaid
flowchart LR
    Ref["Setpoint r(t)<br/>(Weaver V2 semconv +<br/>dotfiles #PolicyConfig)"] --> Proj["Projector / Compiler<br/>(cargo -Zscript +<br/>dotfiles projector)"]
    Proj --> Cfg["Closed Host Config<br/>(deny_unknown_fields JSON)"]
    Cfg --> Daemon["Observer / Daemon (telemetryd)<br/>(proc/sys + inotify settings.json +<br/>agy NDJSON tap + redaction filter)"]
    Plant["Controlled Plant P(s)<br/>(4 Hosts + agy CLI/Desktop +<br/>Hooks + QMP/Thermal/GPU)"] --> Daemon
    Daemon -->|"OTLP/gRPC or HTTP<br/>(bounded metrics + redacted spans)"| LiveCheck["Weaver live-check / Collector<br/>(Comparator e_otel)"]
    Daemon -->|"Local gRPC (UDS / mTLS)<br/>(GetAgyStatus, WatchAgyEvents)"| Guard["Controller C(s)<br/>(agy-admin-golang pkg/guard +<br/>cuelang.org/go v0.18.1)"]
    Guard -->|"Allow / Deny / Hold"| Plant
    LiveCheck -->|"Policy Findings"| Ref
```

## 2. Three-Repo Ownership & Authority Order

```text
telemetryd repo (Rust binary + .proto + config.schema.json)
  + agy-admin-golang (Weaver V2 semconv + cargo -Zscript bridge + pkg/guard)
  -> vendor config_gen.cue + semconv_gen.cue into dotfiles/.admin/contracts/telemetry/
  -> dotfiles #PolicyConfig + fixtures/{positive,negative} (just vet)
  -> dotfiles/.admin/contracts/projector/main.cue (just build / check / deploy)
  -> live ~/.config/telemetryd/<host>.json
  -> telemetryd runtime observation (read-only) -> OTLP + local gRPC
```

| Repo | Owns | Does Not Own |
| --- | --- | --- |
| **External `telemetryd` repo** | Rust static `musl` binary, `daemon.proto`, collectors (`base`, `power_thermal`, `android`, `kvm`, `gpu`, `agy_live`), base `config.schema.json`. | Host-specific values, dotfiles deployment, compositor crates (`pinnacle-*`). |
| **`agy-admin-golang`** | Weaver V2 registry (`semconv/model/`), `scripts/weaver_resolve_and_check.rs`, `pkg/guard` (`cuelang.org/go v0.18.1`), gRPC client & control gates. | Host config projection. |
| **`dotfiles`** | Vendored `config_gen.cue` + `semconv_gen.cue`, `#PolicyConfig`, per-host concrete configs, positive/negative fixtures, `projector` artifacts, `check_live.py`. | Rust source, Cargo crates, or base daemon schema definitions. |

## 3. Control-Element Mapping

| Control Role | Component | Signal / Mechanism | Timescale |
| --- | --- | --- | --- |
| **Setpoint $r(t)$** | `semconv/model/` + `dotfiles/.admin/contracts/{agy,telemetry}` | Desired `agy` `settings.json`, bounded metric enums, `#DefaultRedactedKeys`, host collector set. | Design / Deploy |
| **Sensors $y(t)$** | `telemetryd` collectors (`base`, `power_thermal`, `android`, `kvm`, `gpu`, `agy_live`) | `/proc`, `/sys`, QEMU QMP Unix sockets, `inotify` watch on `settings.json`, `agy` PIDs/RSS, redacted NDJSON stream. | 1s–30s / event-driven |
| **State Estimator $\hat{y}(t)$** | `telemetryd` state store + `agy` drift engine | Settings drift diff (ignoring `trustedWorkspaces`), session liveness (`idle`/`running`/`stalled`/`drifted`), bounded counter rollups. | Real-time |
| **Feedforward Interlock** | Startup config check + pre-export redaction filter | Rejects unknown config fields / `schemaVersion` skew; strips `#DefaultRedactedKeys` and increments `agy.redaction.blocks`. | Startup / Pre-export |
| **Comparator $e(t)$** | `weaver registry live-check` + `pkg/guard` | Flags unmapped OTLP attributes, live `settings.json` drift, or stalled/runaway `agy` sessions. | Continuous / CI |
| **Controller $C(s)$** | `agy-admin-golang` (`pkg/guard`) + `dotfiles` hooks (`swarm_guard.py`) | Gates execution, holds promotion, or runs allowlisted checks. `telemetryd` itself is strictly read-only. | Event-driven |

## 4. Disturbance & Failure-Mode Rejection

| Disturbance $d(t)$ | Failure Mode | Control Mechanism |
| --- | --- | --- |
| **Live `agy` settings drift** | Unreviewed edits weaken `agy` guardrails between `just agy-check` runs. | `inotify` watcher diffs `settings.json` against CUE-projected target (ignoring `trustedWorkspaces`), updates `agy.settings.drift.count`, and streams `settings_drift` via `WatchAgyEvents`. |
| **Prompt / tool-arg secret leak** | Raw `gen_ai.prompt`, `gen_ai.completion`, or `gen_ai.tool.call.arguments` leaks on wire. | `captureRawPrompts: false` in `#PolicyConfig` + pre-export redaction filter + SHA-256 `prompt_digest` only + `agy.redaction.blocks` counter. |
| **Suspend/resume & network drop (CX34 / Pixel)** | Timer burst or unbounded OTLP retry queue causes memory windup. | `MissedTickBehavior::Skip`, bounded ring buffer (`maxQueueSamples`, `drop_oldest`), exponential backoff with jitter. |
| **Runaway or wedged `agy` session** | Agent loops or hangs without visibility. | `agy_live` tracks `/proc/<pid>` CPU/RSS + last `step_update` timestamp; transitions `agy.monitor.state` to `stalled`. |
| **Telemetry self-ingestion loop** | Daemon exports OTLP into its own listener. | Startup assertion verifies `otlp.endpoint` != `transport.grpcBind`. |
| **Upstream QMP / kernel / NDJSON skew** | Minor upstream JSON field addition crashes daemon. | Closed `#[serde(deny_unknown_fields)]` only on projected config; open parsing on QMP, `/proc`/`/sys`, and `agy` NDJSON. |
| **Compositor lock-in** | Daemon cannot run on headless KVM/GPU or Pixel hosts, or breaks on Hyprland. | Zero `pinnacle-*` crates; `compositor` is an optional neutral enum (`none`/`hyprland`/`pinnacle`/`generic`). |

## 5. Stability, Observability & Controllability Criteria

1. **Zero-Gain Observer Isolation:** `telemetryd` never mutates `agy` settings, Git worktrees, or host configs. Separating observation from actuation prevents unstable self-remediation loops.
2. **BIBO Stability & Anti-Windup:** Fixed-capacity OTLP ring buffer (`<= 8192` samples) + bounded `WatchAgyEvents` broadcast channel; closed enum cardinality on all metrics; strict acyclic projection DAG.
3. **Full Observability:** `agy` (`cli` and `desktop`) is observable via process resources (`/proc`), config conformance (`settings.json` drift), and behavioral telemetry (hooks + redacted NDJSON/OTLP).

## 6. Verification Gates (Step-Response Tests)

| Gate | Command / Harness | Expected Steady-State Outcome |
| --- | --- | --- |
| **G1 — Config Closure** | `just vet` in `dotfiles` | All 4 host profiles pass; all 5 negative fixtures fail. |
| **G2 — Weaver V2 Parity** | `cargo +nightly -Zscript scripts/weaver_resolve_and_check.rs` | `#WeaverBridgeResponse.ok == true`; zero diff on `semconv_gen.cue` and generated Rust enums. |
| **G3 — Static `musl` Build** | `cargo build --release --target {x86_64,aarch64}-unknown-linux-musl` | Static binary (`ldd` reports not a dynamic executable); zero `pinnacle-*` dependencies in `Cargo.lock`. |
| **G4 — Drift Step-Response** | Mutate non-`trustedWorkspaces` key in temp `settings.json` | `agy.settings.drift.count` > 0 and `WatchAgyEvents` emits drift within 1 cycle; mutating `trustedWorkspaces` yields 0 drift. |
| **G5 — Redaction Interlock** | Inject `gen_ai.prompt` into synthetic NDJSON stream | Stripped before export; `agy.redaction.blocks` increments by 1. |
| **G6 — Live-Check Closed Loop** | `just telemetry-check` against loopback `weaver registry live-check` | Zero policy violations across enabled collectors. |
