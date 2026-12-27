@experiment(functions)

package telemetry

#Property: close({
	id:              string & =~"^[a-z0-9]+(-[a-z0-9]+)*(\\.[a-z0-9]+(-[a-z0-9]+)*)+$"
	description:     string & !=""
	negativeFixture: string & =~"^fixtures/negative/[a-z0-9-]+$"
})

assertionCatalog: {
	properties: {
		"redaction.no-raw-prompt-capture": #Property & {
			id:              "redaction.no-raw-prompt-capture"
			description:     "agyMonitor.captureRawPrompts must remain false and OTLP redaction must stay enabled."
			negativeFixture: "fixtures/negative/raw-prompt-capture"
		}
		"transport.mtls-on-https": #Property & {
			id:              "transport.mtls-on-https"
			description:     "Any non-UDS https:// gRPC bind must configure TLS with requireClientCert: true."
			negativeFixture: "fixtures/negative/https-without-mtls"
		}
		"cardinality.bounded-metric-labels": #Property & {
			id:              "cardinality.bounded-metric-labels"
			description:     "Exported metrics forbid unbounded labels such as conversationId, PID, path, or argv."
			negativeFixture: "fixtures/negative/high-cardinality-metric"
		}
		"collector.agy-consistency": #Property & {
			id:              "collector.agy-consistency"
			description:     "agyMonitor.enabled == true requires agy_live in collectors."
			negativeFixture: "fixtures/negative/agy-monitor-without-collector"
		}
		"compositor.no-pinnacle-lockin": #Property & {
			id:              "compositor.no-pinnacle-lockin"
			description:     "Daemon config accepts neutral compositor values (none, hyprland, pinnacle, generic) and never requires a compositor-specific field."
			negativeFixture: "fixtures/negative/pinnacle-lockin-required"
		}
	}
}
