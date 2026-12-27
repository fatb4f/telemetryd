package negative

import "dotfiles.local/admin/.admin/contracts/telemetry"

// Must fail: captureRawPrompts cannot be enabled.
badConfig: telemetry.#PolicyConfig & telemetry.hosts.cx34 & {
	agyMonitor: captureRawPrompts: true
}
