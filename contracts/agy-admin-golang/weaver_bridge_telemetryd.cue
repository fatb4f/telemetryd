// contracts/agy-admin-golang/weaver_bridge_telemetryd.cue
// Drop-in request target for agy-admin-golang/contracts/common/weaver_bridge.cue
// Executed via: cue export ./contracts/common -e telemetrydBridgeRequest --out json | cargo +nightly -Zscript scripts/weaver_resolve_and_check.rs
package common

telemetrydBridgeRequest: #WeaverBridgeRequest & {
	registry_dir:          "./semconv/model"
	package_out_dir:       "./semconv/dist"
	policy_dirs:           ["./upstream/opentelemetry-weaver-packages/policies/check"]
	resolved_registry_uri: "resolved.yaml"
	include_unreferenced:  true
	generate_from_package: false
	skip_package:          false
	templates: [
		{
			name:         "cue"
			template_dir: "./semconv/templates"
			target:       "cue"
			output_dir:   "./cue.mod/gen/otel_semconv"
		},
		{
			name:         "rust-telemetryd"
			template_dir: "./semconv/templates"
			target:       "rust"
			output_dir:   "./semconv/dist/rust"
		},
	]
}
