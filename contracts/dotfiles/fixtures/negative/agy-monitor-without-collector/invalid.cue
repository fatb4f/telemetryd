package negative

import "dotfiles.local/admin/.admin/contracts/telemetry"

// Must fail: agyMonitor.enabled == true without agy_live in collectors.
badConfig: telemetry.#PolicyConfig & {
	schemaVersion: "dotfiles.telemetry.daemon/v1"
	schemaUrl:     "https://github.com/fatb4f/telemetryd/schemas/config/v1.json"
	hostProfile:   "cx34"
	compositor:    "generic"
	collectors:    ["base", "power_thermal"]
	transport:     telemetry.hosts.cx34.transport
	otlp:          telemetry.hosts.cx34.otlp
	agyMonitor:    telemetry.hosts.cx34.agyMonitor
}
