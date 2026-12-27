@experiment(functions, openlists, try, shortcircuit)

package telemetry

import "list"

// Closed list boundary matching agy-admin-golang/contracts/agy/telemetry_contracts.cue
#DefaultRedactedKeys: #[
	"gen_ai.prompt",
	"gen_ai.completion",
	"gen_ai.tool.call.arguments",
]

// Local dotfiles policy narrowing on top of vendored #telemetryd_config_schema.
// Mirrors .admin/contracts/agy/settings.cue (#PolicySettings: #agy_cli_settings_schema & { ... }).
#PolicyConfig: #telemetryd_config_schema & {
	// Unique collectors only
	_uniqueCollectors: true & list.UniqueItems(collectors)

	// Base collector is mandatory on every host
	_hasBase: true & list.Contains(collectors, "base")

	// Enforce mTLS whenever binding a non-UDS/non-loopback HTTPS endpoint
	if transport.grpcBind =~ "^https://" {
		transport: tls!: {
			requireClientCert: true
		}
	}

	// Hard safety interlocks: redaction always on, raw prompts never captured
	otlp: {
		redactionEnabled: true
		redactedKeys:     #DefaultRedactedKeys
	}
	agyMonitor: {
		captureRawPrompts: false
		// Preserve runtime-mutated keys (matches agy/check_live.py)
		runtimeMutatedKeys: ["trustedWorkspaces", ...string]
	}

	// Collector <-> agyMonitor consistency
	if agyMonitor.enabled {
		_hasAgyCollector: true & list.Contains(collectors, "agy_live")
	}
	if !agyMonitor.enabled {
		_noAgyCollector: true & !list.Contains(collectors, "agy_live")
	}
}

// Concrete per-host configurations projected by dotfiles/.admin/contracts/projector/main.cue
hosts: {
	cx34: #PolicyConfig & {
		schemaVersion: "dotfiles.telemetry.daemon/v1"
		schemaUrl:     "https://github.com/fatb4f/telemetryd/schemas/config/v1.json"
		hostProfile:   "cx34"
		compositor:    "generic"
		collectors:    ["base", "power_thermal", "agy_live"]
		transport: {
			grpcBind:   "unix:///run/user/1000/telemetryd.sock"
			socketMode: "0600"
		}
		otlp: {
			endpoint:               "http://127.0.0.1:4317"
			protocol:               "grpc"
			flushIntervalMs:        5000
			maxQueueSamples:        1024
			dropPolicy:             "drop_oldest"
			redactionEnabled:       true
			redactedKeys:           #DefaultRedactedKeys
			allowLoopbackLiveCheck: true
		}
		agyMonitor: {
			enabled:            true
			surfaces:           ["cli", "desktop"]
			settingsLivePath:   "/home/_404/.gemini/antigravity-cli/settings.json"
			runtimeMutatedKeys: ["trustedWorkspaces"]
			streamNdjsonSock:   "unix:///run/user/1000/agy-stream.sock"
			processMatchNames:  ["agy"]
			pollIntervalMs:     5000
			settingsDriftCheck: true
			captureRawPrompts:  false
		}
	}

	pixel: #PolicyConfig & {
		schemaVersion: "dotfiles.telemetry.daemon/v1"
		schemaUrl:     "https://github.com/fatb4f/telemetryd/schemas/config/v1.json"
		hostProfile:   "pixel"
		compositor:    "none"
		collectors:    ["base", "power_thermal", "android"]
		transport: {
			grpcBind:   "unix:///data/local/tmp/telemetryd.sock"
			socketMode: "0600"
		}
		otlp: {
			endpoint:               "http://127.0.0.1:4318"
			protocol:               "http_proto"
			flushIntervalMs:        15000
			maxQueueSamples:        512
			dropPolicy:             "drop_oldest"
			redactionEnabled:       true
			redactedKeys:           #DefaultRedactedKeys
			allowLoopbackLiveCheck: false
		}
		agyMonitor: {
			enabled:            false
			surfaces:           []
			settingsLivePath:   "/data/local/tmp/agy/settings.json"
			runtimeMutatedKeys: ["trustedWorkspaces"]
			processMatchNames:  ["agy"]
			pollIntervalMs:     15000
			settingsDriftCheck: false
			captureRawPrompts:  false
		}
	}

	kvm: #PolicyConfig & {
		schemaVersion: "dotfiles.telemetry.daemon/v1"
		schemaUrl:     "https://github.com/fatb4f/telemetryd/schemas/config/v1.json"
		hostProfile:   "kvm"
		compositor:    "none"
		collectors:    ["base", "kvm", "agy_live"]
		transport: {
			grpcBind:   "unix:///run/telemetryd/daemon.sock"
			socketMode: "0640"
		}
		otlp: {
			endpoint:               "http://127.0.0.1:4317"
			protocol:               "grpc"
			flushIntervalMs:        5000
			maxQueueSamples:        2048
			dropPolicy:             "drop_oldest"
			redactionEnabled:       true
			redactedKeys:           #DefaultRedactedKeys
			allowLoopbackLiveCheck: true
		}
		agyMonitor: {
			enabled:            true
			surfaces:           ["cli"]
			settingsLivePath:   "/home/_404/.gemini/antigravity-cli/settings.json"
			runtimeMutatedKeys: ["trustedWorkspaces"]
			processMatchNames:  ["agy"]
			pollIntervalMs:     5000
			settingsDriftCheck: true
			captureRawPrompts:  false
		}
	}

	gpu: #PolicyConfig & {
		schemaVersion: "dotfiles.telemetry.daemon/v1"
		schemaUrl:     "https://github.com/fatb4f/telemetryd/schemas/config/v1.json"
		hostProfile:   "gpu"
		compositor:    "none"
		collectors:    ["base", "gpu", "agy_live"]
		transport: {
			grpcBind:   "unix:///run/telemetryd/daemon.sock"
			socketMode: "0640"
		}
		otlp: {
			endpoint:               "http://127.0.0.1:4317"
			protocol:               "grpc"
			flushIntervalMs:        5000
			maxQueueSamples:        2048
			dropPolicy:             "drop_oldest"
			redactionEnabled:       true
			redactedKeys:           #DefaultRedactedKeys
			allowLoopbackLiveCheck: true
		}
		agyMonitor: {
			enabled:            true
			surfaces:           ["cli"]
			settingsLivePath:   "/home/_404/.gemini/antigravity-cli/settings.json"
			runtimeMutatedKeys: ["trustedWorkspaces"]
			processMatchNames:  ["agy"]
			pollIntervalMs:     5000
			settingsDriftCheck: true
			captureRawPrompts:  false
		}
	}
}
