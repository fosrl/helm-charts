{{- define "pangolin-cli.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" -}}
{{- end }}

{{- define "pangolin-cli.name" -}}
{{- default .Chart.Name .Values.global.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end }}

{{- define "pangolin-cli.fullname" -}}
{{- if .Values.global.fullnameOverride }}{{ .Values.global.fullnameOverride | trunc 63 | trimSuffix "-" }}{{ else }}{{ printf "%s-%s" .Release.Name (include "pangolin-cli.name" .) | trunc 63 | trimSuffix "-" }}{{ end -}}
{{- end }}

{{- define "pangolin-cli.namespace" -}}
{{- default .Release.Namespace .Values.global.namespaceOverride -}}
{{- end }}

{{- /* Resolve effective namespace for an instance. */ -}}
{{- define "pangolin-cli.effectiveNamespace" -}}
{{- $root := .root -}}
{{- $inst := .inst -}}
{{- $result := (include "pangolin-cli.namespace" $root) -}}
{{- $globalNs := default (dict) (get $root.Values "namespace") -}}
{{- if and $globalNs (get $globalNs "name") -}}
{{- $result = $globalNs.name -}}
{{- end -}}
{{- $allowOverride := default false $inst.allowGlobalOverride -}}
{{- $instNs := default (dict) (get $inst "namespace") -}}
{{- if and $allowOverride $instNs (get $instNs "name") -}}
{{- $result = $instNs.name -}}
{{- end -}}
{{- $result -}}
{{- end }}

{{- /* Resolve whether Namespace should be created for an instance. */ -}}
{{- define "pangolin-cli.effectiveNamespaceCreate" -}}
{{- $root := .root -}}
{{- $inst := .inst -}}
{{- $globalNs := default (dict) (get $root.Values "namespace") -}}
{{- $result := false -}}
{{- if and $globalNs (hasKey $globalNs "create") -}}
{{- $result = $globalNs.create -}}
{{- end -}}
{{- $allowOverride := default false $inst.allowGlobalOverride -}}
{{- $instNs := default (dict) (get $inst "namespace") -}}
{{- if and $allowOverride $instNs (hasKey $instNs "create") (not (kindIs "invalid" $instNs.create)) -}}
{{- $result = $instNs.create -}}
{{- end -}}
{{- if $result -}}true{{- else -}}false{{- end -}}
{{- end }}

{{- /* Resolve Namespace labels as JSON map for namespace.yaml. */ -}}
{{- define "pangolin-cli.effectiveNamespaceLabels" -}}
{{- $root := .root -}}
{{- $inst := .inst -}}
{{- $globalNs := default (dict) (get $root.Values "namespace") -}}
{{- $labels := dict -}}
{{- $_ := set $labels "app.kubernetes.io/managed-by" $root.Release.Service -}}
{{- $_ := set $labels "app.kubernetes.io/instance" $root.Release.Name -}}
{{- $_ := set $labels "helm.sh/chart" (include "pangolin-cli.chart" $root) -}}
{{- if and $globalNs (hasKey $globalNs "labels") -}}
{{- range $k, $v := $globalNs.labels -}}
{{- $_ := set $labels $k $v -}}
{{- end -}}
{{- end -}}
{{- $allowOverride := default false $inst.allowGlobalOverride -}}
{{- $instNs := default (dict) (get $inst "namespace") -}}
{{- if and $allowOverride $instNs (hasKey $instNs "labels") -}}
{{- range $k, $v := $instNs.labels -}}
{{- $_ := set $labels $k $v -}}
{{- end -}}
{{- end -}}
{{- toJson $labels -}}
{{- end }}

{{- /* Resolve PSA labels as JSON map for namespace.yaml. */ -}}
{{- define "pangolin-cli.effectivePodSecurity" -}}
{{- $root := .root -}}
{{- $inst := .inst -}}
{{- $psa := dict -}}
{{- $globalNs := default (dict) (get $root.Values "namespace") -}}
{{- $globalPs := default (dict) (get $globalNs "podSecurity") -}}
{{- $allowOverride := default false $inst.allowGlobalOverride -}}
{{- $instNs := default (dict) (get $inst "namespace") -}}
{{- $instPs := dict -}}
{{- if and $allowOverride $instNs -}}
{{- $instPs = default (dict) (get $instNs "podSecurity") -}}
{{- end -}}
{{- range $key := list "enforce" "warn" "audit" -}}
{{- $value := "" -}}
{{- if and $instPs (hasKey $instPs $key) -}}
{{- $value = (index $instPs $key) -}}
{{- else if and $globalPs (hasKey $globalPs $key) -}}
{{- $value = (index $globalPs $key) -}}
{{- end -}}
{{- if $value -}}
{{- $_ := set $psa (printf "pod-security.kubernetes.io/%s" $key) $value -}}
{{- end -}}
{{- end -}}
{{- toJson $psa -}}
{{- end }}

{{- /* Resolve whether tester port should be exposed by Service. */ -}}
{{- define "pangolin-cli.effectiveTestsEnabled" -}}
{{- $root := .root -}}
{{- $inst := .inst -}}
{{- $result := false -}}
{{- if and (hasKey $root.Values.global "tests") (hasKey $root.Values.global.tests "enabled") -}}
{{- $result = $root.Values.global.tests.enabled -}}
{{- end -}}
{{- $allowOverride := default false $inst.allowGlobalOverride -}}
{{- if $allowOverride -}}
{{- $instTests := default (dict) (get $inst "tests") -}}
{{- if and $instTests (hasKey $instTests "enabled") -}}
{{- $result = $instTests.enabled -}}
{{- end -}}
{{- end -}}
{{- if $result -}}true{{- else -}}false{{- end -}}
{{- end }}

{{- define "pangolin-cli.serviceAccountName" -}}
{{- /* Prefer explicit name when provided; guard against missing .Values.serviceAccount */ -}}
{{- $hasSA := hasKey .Values "serviceAccount" -}}
{{- if and $hasSA .Values.serviceAccount.name -}}
  {{- print .Values.serviceAccount.name -}}
{{- else -}}
  {{- /* If the chart is not creating a ServiceAccount, fall back to 'default' */ -}}
  {{- if not $hasSA -}}
    {{- print "default" -}}
  {{- else if eq (index .Values.serviceAccount "create") false -}}
    {{- print "default" -}}
  {{- else -}}
    {{- /* Build fullname + -sa and truncate to 63 chars; strip trailing '-' to satisfy DNS label limits */ -}}
    {{- printf "%s-sa" (include "pangolin-cli.fullname" .) | trunc 63 | trimSuffix "-" -}}
  {{- end -}}
{{- end -}}{{- end }}

{{- define "pangolin-cli.instance.serviceAccountName" -}}
{{- $root := .root -}}
{{- $inst := .inst -}}
{{- $sa := default (dict) $inst.serviceAccount -}}
{{- if $sa.name -}}
  {{- $sa.name -}}
{{- else -}}
  {{- printf "%s-sa" (include "pangolin-cli.instance.fullname" (dict "root" $root "inst" $inst)) | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end }}

{{- define "pangolin-cli.labels" -}}
app.kubernetes.io/name: {{ include "pangolin-cli.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ include "pangolin-cli.chart" . }}
{{- range $k,$v := .Values.global.additionalLabels }}
{{ $k }}: {{ $v | quote }}
{{- end }}
{{- end }}

{{- define "pangolin-cli.selectorLabels" -}}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/component: site
{{- end }}

{{- define "pangolin-cli.instance.selectorLabels" -}}
app.kubernetes.io/instance: {{ $.Release.Name }}
app.kubernetes.io/component: site
pangolin-cli.instance: {{ .name }}
{{- end }}

{{- define "pangolin-cli.instance.fullname" -}}
{{ printf "%s-%s" (include "pangolin-cli.fullname" .root) .inst.name | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- /* Resolve image using global.image with fallback to .Values.image */}}
{{- define "pangolin-cli.image" -}}
{{- $g := .Values.global.image -}}
{{- $l := .Values.image -}}
{{- $registry := default "" $g.registry -}}
{{- $baseRepo := default (default "" $l.repository) $g.repository -}}
{{- /* If a registry is specified but no repository is provided, fail fast to avoid invalid image like ":v1.0.0" */ -}}
{{- if and $registry (eq (trim $baseRepo) "") -}}
{{- fail "pangolin-cli.image: global.image.registry is set but neither .Values.image.repository nor .Values.global.image.repository is specified" -}}
{{- end -}}
{{- $repo := $baseRepo -}}
{{- $digest := default (default "" $l.digest) $g.digest -}}
{{- $tag := default (default .Chart.AppVersion $l.tag) $g.tag -}}
{{- if and $registry $repo }}{{- $repo = printf "%s/%s" $registry $repo -}}{{- end -}}
{{- if $digest -}}
{{- if $repo }}{{ printf "%s@%s" $repo $digest }}{{ end }}
{{- else -}}
{{- if $repo }}{{ printf "%s:%s" $repo $tag }}{{ end }}
{{- end -}}
{{- end }}

{{- /* Resolve imagePullPolicy from global.image.imagePullPolicy with fallback */}}
{{- define "pangolin-cli.imagePullPolicy" -}}
{{- default (default "IfNotPresent" .Values.image.pullPolicy) .Values.global.image.imagePullPolicy -}}
{{- end }}

{{- /* Resolve imagePullSecrets: prefer global.image.imagePullSecrets, then top-level .Values.imagePullSecrets, then .Values.global.imagePullSecrets */}}
{{- define "pangolin-cli.imagePullSecrets" -}}
{{- /* Avoid direct deref of possibly-missing keys to keep linters/Intellisense happy */ -}}
{{- $vals := .Values | default dict -}}
{{- $global := $vals.global | default dict -}}
{{- $gImage := $global.image | default dict -}}
{{- $secrets := coalesce $gImage.imagePullSecrets $vals.imagePullSecrets $global.imagePullSecrets -}}
{{- if $secrets }}
imagePullSecrets:
{{- range $s := $secrets }}
  - name: {{ $s.name | default $s | quote }}
{{- end }}
{{- end }}
{{- end }}

{{- /*
Effective native mode for one instance.

`global.nativeMode.enabled` is a permission gate, not an instruction to make every instance
native. An instance becomes privileged only when it also asks for an operation that needs the
privilege, so enabling the gate alone no longer grants root, privileged, NET_ADMIN and SYS_MODULE
to workloads that never use them. Both native operations are covered: `useNativeInterface`
(USE_NATIVE_INTERFACE) and `useNativeMainInterface` (USE_NATIVE_MAIN_INTERFACE), which builds the
main tunnel as a real kernel device and needs exactly the same capabilities.

Every consumer - security context, env and CLI args - reads this one helper so the two cannot drift.
*/ -}}
{{- define "pangolin-cli.instance.nativeRequested" -}}
{{- $inst := .inst -}}
{{- if or $inst.useNativeInterface $inst.useNativeMainInterface -}}true{{- end -}}
{{- end -}}

{{- define "pangolin-cli.instance.nativeEnabled" -}}
{{- $root := .root -}}
{{- $inst := .inst -}}
{{- if and $root.Values.global.nativeMode.enabled (eq (include "pangolin-cli.instance.nativeRequested" (dict "inst" $inst)) "true") -}}true{{- end -}}
{{- end -}}

{{- define "pangolin-cli.instance.env" -}}
{{- $root := .root -}}
{{- $inst := .inst -}}
{{- $healthFile := default $root.Values.global.health.path $inst.healthFile -}}
{{- $canOverride := (default false $inst.allowGlobalOverride) -}}
{{- $svcAccept := ternary "true" "false" (default false $inst.acceptClients) -}}
{{- $nativeEnabled := eq (include "pangolin-cli.instance.nativeEnabled" (dict "root" $root "inst" $inst)) "true" -}}
{{- $auth := default (dict) $inst.auth -}}
{{- $keys := (default dict (get $auth "keys")) -}}
{{- $endpointKey := (default "PANGOLIN_ENDPOINT" $keys.endpointKey) -}}
{{- $idKey := (default "SITE_ID" $keys.idKey) -}}
{{- $secretKey := (default "SITE_SECRET" $keys.secretKey) -}}
{{- $existing := default "" (get $auth "existingSecretName") -}}
{{- $createSecret := default true (get $auth "createSecret") -}}
{{- $envVarsDirect := default false (get $auth "envVarsDirect") -}}
{{- $hasInlineCredentials := and $inst.pangolinEndpoint $inst.id $inst.secret -}}
{{- $useGeneratedSecret := and $hasInlineCredentials $createSecret (not $envVarsDirect) (not $existing) -}}
{{- $generatedSecretName := include "pangolin-cli.instance.fullname" (dict "root" $root "inst" $inst) -}}
{{- $authSecretName := ternary $existing $generatedSecretName (ne $existing "") -}}
{{- if or $existing $useGeneratedSecret }}
- name: PANGOLIN_ENDPOINT
  valueFrom:
    secretKeyRef:
      name: {{ $authSecretName }}
      key: {{ $endpointKey }}
- name: SITE_ID
  valueFrom:
    secretKeyRef:
      name: {{ $authSecretName }}
      key: {{ $idKey }}
- name: SITE_SECRET
  valueFrom:
    secretKeyRef:
      name: {{ $authSecretName }}
      key: {{ $secretKey }}
{{- else if and $envVarsDirect $hasInlineCredentials }}
- name: PANGOLIN_ENDPOINT
  value: {{ $inst.pangolinEndpoint | quote }}
- name: SITE_ID
  value: {{ $inst.id | quote }}
- name: SITE_SECRET
  value: {{ $inst.secret | quote }}
{{- end }}
{{- if $inst.provisioningKey }}
- name: SITE_PROVISIONING_KEY
  value: {{ $inst.provisioningKey | quote }}
{{- end }}
{{- if $inst.siteName }}
- name: SITE_NAME
  value: {{ $inst.siteName | quote }}
{{- end }}
{{- if and $canOverride $inst.logLevel }}
- name: LOG_LEVEL
  value: {{ $inst.logLevel | quote }}
{{- else if $root.Values.global.logLevel }}
- name: LOG_LEVEL
  value: {{ $root.Values.global.logLevel | quote }}
{{- end }}
{{- if and $inst.mtu (ne (int $inst.mtu) 1280) }}
- name: MTU
  value: {{ printf "%v" $inst.mtu | quote }}
{{- end }}
{{- if $inst.dns }}
- name: DNS
  value: {{ $inst.dns | quote }}
{{- end }}
{{- if $inst.pingInterval }}
- name: PING_INTERVAL
  value: {{ $inst.pingInterval | quote }}
{{- end }}
{{- if $inst.pingTimeout }}
- name: PING_TIMEOUT
  value: {{ $inst.pingTimeout | quote }}
{{- end }}
{{- if and $nativeEnabled $inst.useNativeInterface }}
- name: USE_NATIVE_INTERFACE
  value: "true"
{{- end }}
{{- if and $inst.interface (ne $inst.interface "pangolin") }}
- name: INTERFACE
  value: {{ $inst.interface | quote }}
{{- end }}
{{- if $root.Values.global.health.enabled }}
- name: HEALTH_FILE
  value: {{ $healthFile | quote }}
{{- end }}
{{- if and (kindIs "map" $inst.dockerSocket) $inst.dockerSocket.enabled }}
- name: DOCKER_SOCKET
  value: {{ $inst.dockerSocket.path | quote }}
- name: DOCKER_ENFORCE_NETWORK_VALIDATION
  value: {{ ternary "true" "false" (default false $inst.dockerSocket.enforceNetworkValidation) | quote }}
{{- end }}
{{- if and (kindIs "map" $inst.kubernetes) $inst.kubernetes.enabled }}
- name: KUBERNETES_ENABLED
  value: "true"
{{- $k8sNs := include "pangolin-cli.instance.kubernetesNamespace" (dict "root" $root "inst" $inst) }}
{{- if $k8sNs }}
- name: KUBERNETES_NAMESPACE
  value: {{ $k8sNs | quote }}
{{- end }}
{{- end }}
{{- if and (kindIs "map" $inst.updown) $inst.updown.enabled }}
- name: UPDOWN_SCRIPT
  value: {{ printf "%s/%s" (default "/opt/pangolin/updown" $inst.updown.mountPath) (default "updown.sh" $inst.updown.fileName) | quote }}
{{ end }}
{{- $cp := (default (dict) $inst.configPersistence) -}}
{{- $cpEnabled := and (kindIs "map" $cp) (default false $cp.enabled) -}}
{{- if $cpEnabled }}
- name: CONFIG_FILE
  value: {{ printf "%s/%s" (trimSuffix "/" (default "/var/lib/pangolin" $cp.mountPath)) (default "config.json" $cp.fileName) | quote }}
{{- else if $inst.configFile }}
- name: CONFIG_FILE
  value: {{ $inst.configFile | quote }}
{{- end }}
{{- if $inst.port }}
- name: PORT
  value: {{ $inst.port | quote }}
{{- end }}
{{- if $inst.noCloud }}
- name: NO_CLOUD
  value: "true"
{{- end }}
{{- if $inst.disableClients }}
- name: DISABLE_CLIENTS
  value: "true"
{{- end }}
{{- if $inst.disableSSH }}
- name: DISABLE_SSH
  value: "true"
{{- end }}
{{- if and $nativeEnabled $inst.useNativeMainInterface }}
- name: USE_NATIVE_MAIN_INTERFACE
  value: "true"
{{- end }}
{{- if and $inst.interfaceMain (ne $inst.interfaceMain "pangolin") }}
- name: INTERFACE_MAIN
  value: {{ $inst.interfaceMain | quote }}
{{- end }}
{{- if $inst.udpProxyIdleTimeout }}
- name: SITE_UDP_PROXY_IDLE_TIMEOUT
  value: {{ $inst.udpProxyIdleTimeout | quote }}
{{- end }}
{{- if $inst.localEndpointInterfaces }}
- name: LOCAL_ENDPOINT_INTERFACES
  value: {{ join "," $inst.localEndpointInterfaces | quote }}
{{- end }}
{{- $authDaemon := default (dict) $inst.authDaemon }}
{{- if and $authDaemon.keySecretName $authDaemon.keySecretKey }}
- name: AD_KEY
  valueFrom:
    secretKeyRef:
      name: {{ $authDaemon.keySecretName | quote }}
      key: {{ $authDaemon.keySecretKey | quote }}
{{- end }}
{{- if $authDaemon.principalsFile }}
- name: AD_PRINCIPALS_FILE
  value: {{ $authDaemon.principalsFile | quote }}
{{- end }}
{{- if $authDaemon.caCertPath }}
- name: AD_CA_CERT_PATH
  value: {{ $authDaemon.caCertPath | quote }}
{{- end }}
{{- if $authDaemon.generateRandomPassword }}
- name: AD_GENERATE_RANDOM_PASSWORD
  value: "true"
{{- end }}
{{- if $inst.blueprintFile }}
- name: BLUEPRINT_FILE
  value: {{ $inst.blueprintFile | quote }}
{{- end }}
{{- if $inst.provisioningBlueprintFile }}
- name: PROVISIONING_BLUEPRINT_FILE
  value: {{ $inst.provisioningBlueprintFile | quote }}
{{- end }}
{{- if $inst.enforceHcCert }}
- name: ENFORCE_HC_CERT
  value: "true"
{{- end }}
{{- /* Metrics and OTEL env vars. Resolved through pangolin-cli.effectiveMetrics so a
       per-instance metrics block configures the container it belongs to - the
       container port already came from the effective metrics while every env var
       came from global, so an instance could declare metrics and get a port with
       no exporter behind it. */ -}}
{{- $gm := (default (dict) $root.Values.global.metrics) -}}
{{- $m := (include "pangolin-cli.effectiveMetrics" (list $inst $gm)) | fromJson -}}
{{- if $m.pprofEnabled }}
- name: SITE_PPROF_ENABLED
  value: "true"
{{- end }}
{{- if $m.enabled }}
{{- /* The site serves /metrics only when this is set, so without it the Service,
       PodMonitor and ServiceMonitor the chart renders all scraped a closed port. */}}
- name: SITE_METRICS_PROMETHEUS_ENABLED
  value: "true"
{{- $listenAddr := include "pangolin-cli.metrics.listenAddr" $m }}
{{- if ne $listenAddr "127.0.0.1:2112" }}
- name: SITE_ADMIN_ADDR
  value: {{ $listenAddr | quote }}
{{- end }}
{{- if $m.asyncBytes }}
- name: SITE_METRICS_ASYNC_BYTES
  value: "true"
{{- end }}
{{- if $m.region }}
- name: SITE_REGION
  value: {{ $m.region | quote }}
{{- end }}
{{- if $m.otlpEnabled }}
- name: SITE_METRICS_OTLP_ENABLED
  value: "true"
{{- end }}
{{- $otel := (default (dict) $m.otel) -}}
{{- if $otel.exporterOtlpEndpoint }}
- name: OTEL_EXPORTER_OTLP_ENDPOINT
  value: {{ $otel.exporterOtlpEndpoint | quote }}
{{- end }}
{{- if $otel.exporterOtlpProtocol }}
- name: OTEL_EXPORTER_OTLP_PROTOCOL
  value: {{ $otel.exporterOtlpProtocol | quote }}
{{- end }}
{{- if $otel.exporterOtlpHeaders }}
- name: OTEL_EXPORTER_OTLP_HEADERS
  value: {{ $otel.exporterOtlpHeaders | quote }}
{{- end }}
{{- if $otel.serviceName }}
- name: OTEL_SERVICE_NAME
  value: {{ $otel.serviceName | quote }}
{{- end }}
{{- end }}
{{- /* mTLS split PEM env vars */ -}}
{{- $mtls := (default (dict) $inst.mtls) -}}
{{- if and $mtls.enabled (eq (default "pkcs12" $mtls.mode) "pem") -}}
{{- $pem := (default (dict) $mtls.pem) -}}
{{- if $pem.clientCertPath }}
- name: TLS_CLIENT_CERT
  value: {{ $pem.clientCertPath | quote }}
{{- end }}
{{- if $pem.clientKeyPath }}
- name: TLS_CLIENT_KEY
  value: {{ $pem.clientKeyPath | quote }}
{{- end }}
{{- if $pem.caPath }}
- name: TLS_CLIENT_CAS
  value: {{ $pem.caPath | quote }}
{{- end }}
{{- else if and $mtls.enabled (eq (default "pkcs12" $mtls.mode) "pkcs12") -}}
{{- $cp := ternary $mtls.certPath "/certs/client.p12" (and (kindIs "map" $mtls) (kindIs "string" $mtls.certPath) (ne $mtls.certPath "")) -}}
- name: TLS_CLIENT_CERT
  value: {{ $cp | quote }}
{{- end }}
{{- include "pangolin-cli.instance.extraEnv" (dict "root" $root "inst" $inst) }}
{{- end }}

{{- define "pangolin-cli.instance.commandArgs" -}}
{{- $inst := .inst -}}
{{- $root := .root -}}
{{- $args := list }}
{{- $canOverride := (default false $inst.allowGlobalOverride) -}}
{{- $auth := default (dict) $inst.auth -}}
{{- $existing := get $auth "existingSecretName" -}}
{{- $createSecret := default true (get $auth "createSecret") -}}
{{- $envVarsDirect := default false (get $auth "envVarsDirect") -}}
{{- $hasInlineCredentials := and $inst.pangolinEndpoint $inst.id $inst.secret -}}
{{- $dockerSocket := default (dict) $inst.dockerSocket -}}
{{- $updown := default (dict) $inst.updown -}}
{{- $mtls := default (dict) $inst.mtls -}}
{{- if not $existing }}
  {{- $args = append $args (printf "--endpoint=%s" $inst.pangolinEndpoint) }}
  {{- if $inst.id }}{{- $args = append $args (printf "--id=%s" $inst.id) }}{{- end }}
{{- end }}
{{- if and $inst.mtu (ne (int $inst.mtu) 1280) }}{{- $args = append $args (printf "--mtu=%v" $inst.mtu) }}{{- end }}
{{- if $inst.dns }}{{- $args = append $args (printf "--dns=%s" $inst.dns) }}{{- end }}
{{- if $inst.pingInterval }}{{- $args = append $args (printf "--ping-interval=%s" $inst.pingInterval) }}{{- end }}
{{- if $inst.pingTimeout }}{{- $args = append $args (printf "--ping-timeout=%s" $inst.pingTimeout) }}{{- end }}
{{- if and $canOverride $inst.logLevel }}{{- $args = append $args (printf "--log-level=%s" $inst.logLevel) }}{{- else if $root.Values.global.logLevel }}{{- $args = append $args (printf "--log-level=%s" $root.Values.global.logLevel) }}{{- end }}
{{- if and (eq (include "pangolin-cli.instance.nativeEnabled" (dict "root" $root "inst" $inst)) "true") $inst.useNativeInterface }}{{- $args = append $args "--native" }}{{- end }}
{{- if and $inst.interface (ne $inst.interface "pangolin") }}{{- $args = append $args (printf "--interface=%s" $inst.interface) }}{{- end }}
{{- if $root.Values.global.health.enabled }}{{- $args = append $args (printf "--health-file=%s" (default $root.Values.global.health.path $inst.healthFile)) }}{{- end }}
{{- if $dockerSocket.enabled }}{{- $args = append $args (printf "--docker-socket=%s" $dockerSocket.path) }}{{- end }}
{{- if and $dockerSocket.enabled $dockerSocket.enforceNetworkValidation }}{{- $args = append $args "--docker-enforce-network-validation" }}{{- end }}
{{- if and (kindIs "map" $inst.kubernetes) $inst.kubernetes.enabled }}{{- $args = append $args "--kubernetes" }}{{- $k8sNs := include "pangolin-cli.instance.kubernetesNamespace" (dict "root" $root "inst" $inst) }}{{- if $k8sNs }}{{- $args = append $args (printf "--kubernetes-namespace=%s" $k8sNs) }}{{- end }}{{- end }}
{{- if $updown.enabled }}{{- $args = append $args (printf "--updown=%s/%s" (default "/opt/pangolin/updown" $updown.mountPath) (default "updown.sh" $updown.fileName)) }}{{- end }}
{{- if $mtls.enabled }}{{- $args = append $args (printf "--tls-client-cert=%s" $mtls.certPath) }}{{- end }}
{{- if $inst.port }}{{- $args = append $args (printf "--port=%s" $inst.port) }}{{- end }}
{{- if $inst.noCloud }}{{- $args = append $args "--no-cloud" }}{{- end }}
{{- if $inst.disableClients }}{{- $args = append $args "--disable-clients" }}{{- end }}
{{- if $inst.disableSSH }}{{- $args = append $args "--disable-ssh" }}{{- end }}
{{- if and (eq (include "pangolin-cli.instance.nativeEnabled" (dict "root" $root "inst" $inst)) "true") $inst.useNativeMainInterface }}{{- $args = append $args "--native-main" }}{{- end }}
{{- if and $inst.interfaceMain (ne $inst.interfaceMain "pangolin") }}{{- $args = append $args (printf "--interface-main=%s" $inst.interfaceMain) }}{{- end }}
{{- if $inst.preferEndpoint }}{{- $args = append $args (printf "--prefer-endpoint=%s" $inst.preferEndpoint) }}{{- end }}
{{- if $inst.udpProxyIdleTimeout }}{{- $args = append $args (printf "--udp-proxy-idle-timeout=%s" $inst.udpProxyIdleTimeout) }}{{- end }}
{{- if $inst.localEndpointInterfaces }}{{- $args = append $args (printf "--local-endpoint-interfaces=%s" (join "," $inst.localEndpointInterfaces)) }}{{- end }}
{{- if $inst.blueprintFile }}{{- $args = append $args (printf "--blueprint-file=%s" $inst.blueprintFile) }}{{- end }}
{{- if $inst.enforceHcCert }}{{- $args = append $args "--enforce-hc-cert" }}{{- end }}
{{- /* Metrics CLI args */ -}}
{{- $gm := (default (dict) $root.Values.global.metrics) -}}
{{- if $gm.enabled }}
{{- if and $gm.adminAddr (ne $gm.adminAddr "127.0.0.1:2112") }}{{- $args = append $args (printf "--metrics-admin-addr=%s" $gm.adminAddr) }}{{- end }}
{{- if $gm.asyncBytes }}{{- $args = append $args "--metrics-async-bytes" }}{{- end }}
{{- if $gm.region }}{{- $args = append $args (printf "--region=%s" $gm.region) }}{{- end }}
{{- if $gm.otlpEnabled }}{{- $args = append $args "--otlp" }}{{- end }}
{{- $otel := (default (dict) $gm.otel) -}}
{{- if $otel.exporterOtlpEndpoint }}{{- $args = append $args (printf "--otel-exporter-otlp-endpoint=%s" $otel.exporterOtlpEndpoint) }}{{- end }}
{{- end }}
{{- /* mTLS: handle both pkcs12 and pem modes via CLI */ -}}
{{- $mtls := (default (dict) $inst.mtls) -}}
{{- if and $mtls.enabled (eq (default "pkcs12" $mtls.mode) "pem") -}}
{{- $pem := (default (dict) $mtls.pem) -}}
{{- if $pem.clientCertPath }}{{- $args = append $args (printf "--tls-client-cert-file=%s" $pem.clientCertPath) }}{{- end }}
{{- if $pem.clientKeyPath }}{{- $args = append $args (printf "--tls-client-key=%s" $pem.clientKeyPath) }}{{- end }}
{{- if $pem.caPath }}{{- $args = append $args (printf "--tls-client-ca=%s" $pem.caPath) }}{{- end }}
{{- else if and $mtls.enabled (eq (default "pkcs12" $mtls.mode) "pkcs12") -}}
{{- $cp := ternary $mtls.certPath "/certs/client.p12" (and (kindIs "map" $mtls) (kindIs "string" $mtls.certPath) (ne $mtls.certPath "")) -}}
{{- $args = append $args (printf "--tls-client-cert=%s" $cp) }}{{- end }}
{{ include "pangolin-cli.command" . }}
{{- range $args }}
  - {{ . | quote }}
{{- end }}
{{- end }}

{{- /*
pangolin-cli.command is the container command for every instance, in both env and
useCommandArgs mode. The site tunnel is the `up site` subcommand of the pangolin-cli
binary.

The image's /entrypoint.sh is bypassed on purpose. It runs update-ca-certificates
under `set -e`, which exits 1 as the chart's default non-root user on a read-only
root filesystem, and it only routes to `up site` when SITE_ID and SITE_SECRET are
both set, so a provisioning-key install would never start the tunnel.
*/ -}}
{{- define "pangolin-cli.command" -}}
command:
  - pangolin-cli
args:
  - up
  - site
{{- end }}

{{- /* Merged extra envs: instance overrides global; stable key order */ -}}
{{- /*
  Helper: pangolin-cli.instance.kubernetesNamespace
  The namespace an instance watches for annotated Services: kubernetes.namespace, else the
  instance's own namespace when kubernetes.ownNamespace is set. Empty means all namespaces,
  or Kubernetes Service discovery is off.
*/ -}}
{{- define "pangolin-cli.instance.kubernetesNamespace" -}}
{{- $inst := .inst -}}
{{- if and (kindIs "map" $inst.kubernetes) $inst.kubernetes.enabled -}}
{{- if $inst.kubernetes.namespace -}}
{{- $inst.kubernetes.namespace -}}
{{- else if $inst.kubernetes.ownNamespace -}}
{{- include "pangolin-cli.effectiveNamespace" . -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{- /*
  Helper: pangolin-cli.instance.extraEnvFrom
  Renders envFrom for the main container: global.extraEnvFrom followed by the instance's
  extraEnvFrom. Entries in env (including extraEnv) take precedence over envFrom.
*/ -}}
{{- define "pangolin-cli.instance.extraEnvFrom" -}}
{{- $all := concat (default (list) .root.Values.global.extraEnvFrom) (default (list) .inst.extraEnvFrom) -}}
{{- if $all }}
envFrom:
  {{- toYaml $all | nindent 2 }}
{{- end }}
{{- end -}}

{{- define "pangolin-cli.instance.extraEnv" -}}
{{- $root := .root -}}
{{- $inst := .inst -}}
{{- $g := (default (dict) $root.Values.global.extraEnv) -}}
{{- $i := (default (dict) $inst.extraEnv) -}}
{{- $merged := mergeOverwrite (deepCopy $g) $i -}}
{{- $keys := keys $merged | sortAlpha -}}
{{- range $k := $keys }}
- name: {{ $k }}
  value: {{ (index $merged $k) | quote }}
{{- end }}
{{- end }}

{{- /*
  Helper: pangolin-cli.effectiveMetrics
  Usage: include "pangolin-cli.effectiveMetrics" (list $inst $gm)
  Returns: JSON-encoded merged metrics (global merged with instance.metrics when allowGlobalOverride is true), parsed back to map via fromJson when used.
*/ -}}
{{- /*
pangolin-cli.metrics.listenAddr resolves the address the site is actually told to bind
(SITE_ADMIN_ADDR), and is the single source of truth for the metrics port (#16).

`metrics.port` predates `adminAddr` and used to drive the container port, the
Service targetPort and the scrape annotation while the site kept listening on
adminAddr - so the chart advertised a port nothing was bound to. It is now
deprecated, but an explicitly non-default `metrics.port` combined with a default
adminAddr is still honoured as the listen port, so existing values files keep
rendering the port numbers they already had.
*/ -}}
{{- define "pangolin-cli.metrics.listenAddr" -}}
{{- $m := . -}}
{{- $addr := default ":2112" $m.adminAddr -}}
{{- $legacyPort := $m.port | default 9090 -}}
{{- if and (eq $addr ":2112") (ne (int $legacyPort) 9090) -}}
{{- printf ":%v" $legacyPort -}}
{{- else -}}
{{- $addr -}}
{{- end -}}
{{- end -}}

{{- define "pangolin-cli.metrics.listenPort" -}}
{{- default "2112" (regexFind "[0-9]+$" (include "pangolin-cli.metrics.listenAddr" .)) -}}
{{- end -}}

{{- define "pangolin-cli.effectiveMetrics" -}}
  {{- $inst := index . 0 -}}
  {{- $gm := index . 1 -}}
  {{- $allow := default false $inst.allowGlobalOverride -}}
  {{- /* Emit raw JSON: every caller pipes the result through `fromJson`. Converting
         here as well made the template emit Go's map-print form ("map[enabled:true]"),
         which `fromJson` could not parse - so the merged metrics config silently came
         back empty and the metrics container port was never rendered (#16). */ -}}
  {{- if $allow -}}
    {{- $im := (default (dict) $inst.metrics) -}}
    {{- toJson (mergeOverwrite (deepCopy $gm) $im) -}}
  {{- else -}}
    {{- toJson $gm -}}
  {{- end -}}
{{- end }}
