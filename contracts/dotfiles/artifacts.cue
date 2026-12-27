package telemetry

import (
	"encoding/json"
	"dotfiles.local/admin/.admin/contracts/foundation"
)

// Projected per-host JSON configs consumed by external telemetryd binaries.
// Note: Add "telemetry" to foundation.#DomainID and import this package in
// .admin/contracts/projector/main.cue to include in `just build` / `just deploy`.
artifacts: [...foundation.#Artifact] & [
	for hostName, cfg in hosts {
		id:       "telemetryd-\(hostName)-config"
		owner:    "telemetry"
		relPath:  ".config/telemetryd/\(hostName).json"
		kind:     "file"
		mode:     "0600"
		contents: json.Indent(json.Marshal(cfg), "", "  ") + "\n"
	},
]
