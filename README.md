# `telemetryd` Architecture Pack (Host Telemetry + Live `agy` Monitoring)

Self-contained specification, schemas, CUE v0.18.1 contracts, and control-theory blueprint for running a **standalone static Rust daemon (`telemetryd`)** across 4 hosts (`cx34`, `pixel`, `kvm`, `gpu`) with **live `agy` monitoring**, config projected from `dotfiles` (replacing chezmoi), and telemetry validated by **OpenTelemetry Weaver V2** via `agy-admin-golang`'s `cargo +nightly -Zscript` bridge.

## Contents

```text
telemetryd-architecture-pack/
├── README.md
├── AGENTS.md
├── control-theory-blueprint.md
├── schema/
│   ├── config.schema.json                  # Upstream JSON Schema owned by telemetryd repo
│   ├── proto/telemetry/v1/daemon.proto     # Compositor-agnostic gRPC API (tonic 0.13.1 / prost 0.13.5)
│   └── semconv/model/telemetry_daemon.yaml # Weaver V2 (definition/2) metrics & attributes
└── contracts/
    ├── telemetryd/                         # Upstream generated CUE schemas exported by telemetryd
    │   ├── config_gen.cue
    │   └── semconv_gen.cue
    ├── agy-admin-golang/                   # Bridge target for cargo +nightly -Zscript
    │   └── weaver_bridge_telemetryd.cue
    └── dotfiles/                           # Drop-in package for dotfiles/.admin/contracts/telemetry/
        ├── config_gen.cue
        ├── semconv_gen.cue
        ├── policy.cue
        ├── properties.cue
        ├── artifacts.cue
        ├── check_live.py
        └── fixtures/
            ├── positive/main.cue
            └── negative/
                ├── raw-prompt-capture/invalid.cue
                ├── https-without-mtls/invalid.cue
                ├── high-cardinality-metric/invalid.cue
                ├── agy-monitor-without-collector/invalid.cue
                └── pinnacle-lockin-required/invalid.cue
```

## Integration Checklist

### 1. External `telemetryd` Repo
- Copy `schema/proto/telemetry/v1/daemon.proto` into `crates/telemetry-api-defs/proto/telemetry/v1/daemon.proto`.
- Mirror `pinnacle-api-defs` (`edition = "2024"`, `tonic = "0.13.1"`, `prost = "0.13.5"`, `tonic-build = "0.13.1"`), with **zero** compositor dependencies.
- Keep `schema/config.schema.json` in sync with your `#[serde(deny_unknown_fields)]` config structs.

### 2. `agy-admin-golang` Repo
- Copy `schema/semconv/model/telemetry_daemon.yaml` into `semconv/model/`.
- Merge `contracts/agy-admin-golang/weaver_bridge_telemetryd.cue` into `contracts/common/weaver_bridge.cue`.
- Run `cue export ./contracts/common -e telemetrydBridgeRequest --out json | cargo +nightly -Zscript scripts/weaver_resolve_and_check.rs`.

### 3. `dotfiles` Repo
- Copy `contracts/dotfiles/` into `.admin/contracts/telemetry/`.
- Add `"telemetry"` to `#DomainID` in `.admin/contracts/foundation/types.cue` and `domains` in `.admin/contracts/agy/swarm/profile.cue`.
- Import `"dotfiles.local/admin/.admin/contracts/telemetry"` in `.admin/contracts/projector/main.cue` and append `for a in telemetry.artifacts {a}` to `_artifacts`.
- Add a `telemetry-check` recipe in `justfile`:
  ```just
  telemetry-check host="cx34":
      python3 -I .admin/contracts/telemetry/check_live.py --cue {{cue}} --host {{host}}
  ```
- Verify with `just vet`, `just tree`, and `just check`.
