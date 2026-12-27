package negative

import "dotfiles.local/admin/.admin/contracts/telemetry"

// Must fail: unbounded conversationId is forbidden in closed metric attribute sets.
badMetric: telemetry.#AgySessionMetricAttrs & {
	"agy.surface":         "cli"
	"agy.monitor.state":   "running"
	"agy.conversation.id": "conv-unbounded-123"
}
