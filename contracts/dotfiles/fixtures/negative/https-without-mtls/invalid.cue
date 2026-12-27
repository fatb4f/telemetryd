package negative

import "dotfiles.local/admin/.admin/contracts/telemetry"

// Must fail: https:// gRPC bind requires tls with requireClientCert: true.
badConfig: telemetry.#PolicyConfig & {
	schemaVersion: "dotfiles.telemetry.daemon/v1"
	schemaUrl:     "https://github.com/fatb4f/telemetryd/schemas/config/v1.json"
	hostProfile:   "kvm"
	compositor:    "none"
	collectors:    ["base", "kvm"]
	transport: {
		grpcBind: "https://10.0.0.10:9443"
	}
	otlp:       telemetry.hosts.kvm.otlp
	agyMonitor: telemetry.hosts.pixel.agyMonitor
}
