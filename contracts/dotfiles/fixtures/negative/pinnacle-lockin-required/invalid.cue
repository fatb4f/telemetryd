package negative

import "dotfiles.local/admin/.admin/contracts/telemetry"

// Must fail: closed config rejects compositor-specific Pinnacle fields.
badConfig: telemetry.#PolicyConfig & telemetry.hosts.cx34 & {
	pinnacleSocketPath: "/run/user/1000/pinnacle.sock"
}
