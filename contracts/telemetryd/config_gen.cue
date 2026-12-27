// Code generated from schema/config.schema.json (upstream telemetryd repo).
// Vendored into dotfiles/.admin/contracts/telemetry/config_gen.cue (mirrors agy/settings_gen.cue).
// DO NOT EDIT BY HAND.
package telemetry

#HostProfile: "cx34" | "pixel" | "kvm" | "gpu"
#Compositor:  "none" | "hyprland" | "pinnacle" | "generic"
#Collector:   "base" | "power_thermal" | "android" | "kvm" | "gpu" | "agy_live"
#AgySurface:  "cli" | "desktop"

#TlsConfig: close({
	caCertPath:        string & !=""
	serverCertPath:    string & !=""
	serverKeyPath:     string & !=""
	requireClientCert: bool
})

#TransportConfig: close({
	grpcBind:    string & =~"^(unix:///.+|127\\.0\\.0\\.1:[0-9]+|https://.+)$"
	socketMode?: string & =~"^0[67][04]0$"
	tls?:        #TlsConfig
})

#OtlpConfig: close({
	endpoint:               string & =~"^https?://.+"
	protocol:               "grpc" | "http_proto"
	flushIntervalMs:        int & >=1000 & <=60000
	maxQueueSamples:        int & >=64 & <=8192
	dropPolicy:             "drop_oldest"
	redactionEnabled:       bool
	redactedKeys:           [...string & !=""]
	allowLoopbackLiveCheck: bool
})

#AgyMonitorConfig: close({
	enabled:            bool
	surfaces:           [...#AgySurface]
	settingsLivePath:   string & =~"^/.+/settings\\.json$"
	runtimeMutatedKeys: [...string & !=""]
	hooksLogPath?:      string & =~"^/.+"
	streamNdjsonSock?:  string & =~"^unix:///.+"
	processMatchNames:  [...string & !=""]
	pollIntervalMs:     int & >=1000 & <=30000
	settingsDriftCheck: bool
	captureRawPrompts:  bool
})

#telemetryd_config_schema: close({
	schemaVersion: "dotfiles.telemetry.daemon/v1"
	schemaUrl:     string & =~"^https://.+"
	hostProfile:   #HostProfile
	compositor:    #Compositor
	collectors:    [#Collector, ...#Collector]
	transport:     #TransportConfig
	otlp:          #OtlpConfig
	agyMonitor:    #AgyMonitorConfig
})
