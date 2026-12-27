package positive

import "dotfiles.local/admin/.admin/contracts/telemetry"

validCx34:  telemetry.#PolicyConfig & telemetry.hosts.cx34
validPixel: telemetry.#PolicyConfig & telemetry.hosts.pixel
validKvm:   telemetry.#PolicyConfig & telemetry.hosts.kvm
validGpu:   telemetry.#PolicyConfig & telemetry.hosts.gpu

validAgyMetric: telemetry.#AgySessionMetricAttrs & {
	"agy.surface":       "cli"
	"agy.monitor.state": "running"
}
