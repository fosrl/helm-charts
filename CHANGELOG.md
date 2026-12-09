<!-- markdownlint-disable MD024 -->
# Changelog

All notable changes to this repository are documented in this file.

This changelog is chart-scoped to support multiple charts over time.

---

## Pangolin Chart (`charts/pangolin`)

### 0.4.0 - 2026-12-09

#### Added

- `traefik.service.loadBalancerClass` and `gerbil.service.loadBalancerClass` set the load
  balancer class of the Services
  ([#82](https://github.com/fosrl/helm-charts/issues/82)).
- `traefik.config.acmeDnsProvider` and `traefik.extraEnv` let the chart-managed Traefik
  use any ACME DNS provider instead of only Cloudflare
  ([#79](https://github.com/fosrl/helm-charts/issues/79)).
- `traefik.config.kubernetesCRDProvider.enabled` and
  `traefik.config.kubernetesIngressProvider.enabled` turn off the Kubernetes providers of
  the chart-managed Traefik ([#81](https://github.com/fosrl/helm-charts/issues/81)). With
  both off, the chart renders no Traefik ClusterRole and mounts no ServiceAccount token
  into the Traefik container.

#### Fixed

- The chart-managed Traefik routes the dashboard host to Pangolin in standalone mode
  ([#83](https://github.com/fosrl/helm-charts/issues/83)). Check that
  `traefik.config.dynamicRouters.host` is the host of `pangolin.config.app.dashboard_url`,
  or set `traefik.config.dynamicRouters.enabled: false` if you route it yourself.

### 0.3.0 - 2026-12-08

#### Fixed

- The default `pangolin.config.rate_limits.auth.max_requests` is `500`, Pangolin's own
  default, instead of `10`. Clients poll once a second during browser sign-in, so the old
  value blocked them ([#74](https://github.com/fosrl/helm-charts/issues/74)). If you set
  this value yourself, keep it at 60 or more.

#### Added

- `pangolin.traefikConfigToken` requires a bearer token on `GET /api/v1/traefik-config`
  (Pangolin's `traefik.config_token`). Off by default. The token comes from a Secret,
  yours or a generated one. An init container writes it into `config.yml`, and the
  chart-managed Traefik and pangolin-kube-controller send it. A Traefik you run yourself
  must send it too. Traefik logs the token at log level `DEBUG`. Restart the Pangolin,
  Traefik and controller workloads after changing it.

#### Changed

- Pangolin `1.28.1`.
- `pangolin.config.flags.allow_local_site_internal_targets` is unset by default, so
  Pangolin's own default applies. Pangolin 1.28.1 allows these targets on self-hosted
  installs, which means they are no longer blocked unless you set the flag to `false`.
- The Pangolin startup, liveness and readiness probes call `/api/v1/` instead of
  `/api/v1/traefik-config`, which answers 401 to a probe once a token is set.

### 0.2.0 - 2026-12-07

#### Upgrade notes

Pangolin 1.27.2 and 1.28.0 change behaviour for existing installs. Back up the database
first.

- The 1.28.0 migration stops, and Pangolin does not start, if two identity provider users
  share the same provider and username. Run `pangctl duplicate-users list` in the Pangolin
  container, and `pangctl duplicate-users merge` if it reports any.
- Local site targets that point at `localhost`, loopback, link-local addresses or
  Pangolin, Gerbil, Traefik or Badger are no longer routed. Set
  `pangolin.config.flags.allow_local_site_internal_targets: true` if you rely on them.
- DNS filtering downloads its block lists over HTTPS. With `networkPolicy.enabled`, allow
  that egress through `networkPolicy.pangolin.extraEgress` or
  `networkPolicy.allowExternalEgressHttps`.
- PostgreSQL only: 1.28.0 changes `requestAuditLog.id` from `integer` to `bigint`. This
  also applies when upgrading straight to a later chart version. Pangolin converts the
  column itself if the table is under 1 GiB. If the table is larger, or the conversion
  fails, it logs a warning, leaves the column as `integer` and keeps working. Convert it
  by hand in a maintenance window before the IDs reach the `integer` limit, following
  [the upstream steps](https://docs.pangolin.net/self-host/advanced/request-audit-log-bigint).
  Those use Docker: on Kubernetes, scale the Pangolin workload to 0 instead of stopping
  the container, and run the SQL against your database.

#### Added

- `pangolin.config.flags.allow_local_site_internal_targets`.

#### Changed

- Pangolin `1.28.0`.

### 0.1.0 - 2026-11-18

#### Fixed

- Pangolin can reach Gerbil's HTTP API under the chart's own NetworkPolicy. The Pangolin
  egress policy had no rule for `gerbil.ports.internalApi`, so every peer registration
  failed with `ECONNREFUSED` and no tunnel could come up
  ([#39](https://github.com/fosrl/helm-charts/issues/39)). In host gateway mode the rule
  targets `networkPolicy.gerbil.hostGateway.nodeCIDRs`.
- The chart-managed Traefik starts and stays up. Its probes target `/ping` on
  `traefik.config.adminPort`, but the `traefik` entrypoint was never bound there and
  defaulted to :8080, so every probe failed.
- The chart-managed Traefik can issue certificates. Without persistence `/data` did not
  exist, so Traefik dropped the resolver (`open /data/acme.json: no such file or
  directory`); it is now an `emptyDir` in that case. The resolver also had no challenge,
  so every request failed with `ACME challenge not specified`; it now uses the HTTP
  challenge, or the Cloudflare DNS challenge when `traefik.cloudflare` credentials are
  configured. `traefik.config.acmeCaServer` is applied.
- `traefik.config.acmeDelayBeforeCheck` no longer renders
  `--certificatesresolvers.letsencrypt.acme.delaybeforecheck`, a flag Traefik v3 rejects
  at startup (`field not found`). It now sets the DNS challenge propagation delay.
- The chart-managed Traefik's Kubernetes providers can read the API. Its ServiceAccount
  does not automount a token, so the providers failed every watch; a projected token is
  now mounted into the Traefik container only.
- `traefik.persistence.enabled=true` without `existingClaim` creates the
  `<release>-pangolin-traefik-acme` PVC the Pods mount. Nothing created it before, so the
  Pods stayed Pending.
- The chart-managed Traefik's HTTPS listener moves from container port 8443 to 9443.
  Gerbil's SNI proxy binds 8443, so Traefik failed with `bind: address already in use`
  wherever the two share a network namespace (single mode, and now the Gerbil Pod).
  Gerbil gets `LOCAL_PROXY_PORT=9443` there so its SNI proxy forwards to Traefik. The
  Service ports (80/443) are unchanged.
- `traefik.config.httpEntrypoint`, `httpsEntrypoint` and `certResolver` are applied to the
  chart-managed Traefik; the names were hardcoded.
- The controller Role grants `secrets`. pangolin-kube-controller 0.1.0 writes the client
  CA Secrets that mTLS `TLSOption`s reference.

- `pangolin.config.server.internal_hostname` now defaults to the in-cluster FQDN instead
  of the bare Service name. Badger resolves it from inside the Traefik Pod, so with
  `deployment.traefikNamespace` set it did not resolve at all and Badger answered
  `404 page not found` for every request while the Traefik dashboard still reported the
  router healthy. The same value drives the Pangolin UI and AI gateway URLs
  ([#20](https://github.com/fosrl/helm-charts/issues/20)).
- `pangolin.extraVolumes` / `pangolin.extraVolumeMounts` no longer abort `helm template`.
  The `- {{- toYaml . | nindent N }}` pattern let the whitespace strip eat the list dash
  ([#25](https://github.com/fosrl/helm-charts/issues/25)).
- `networkPolicy.controller.egress.kubernetesApi` now renders a rule by default, so
  `deployment.type=controller` no longer ships with the controller unable to reach the
  Kubernetes API ([#22](https://github.com/fosrl/helm-charts/issues/22)).
- The dashboard `next` port (3002) is now allowed whenever the chart-managed dashboard
  IngressRoute targets it, instead of being blocked by a default that could drift
  ([#22](https://github.com/fosrl/helm-charts/issues/22)).
- `gerbil.startupMode=disabledUntilSetup` is accepted again. A duplicate PANGOLIN-062
  check rejected the value its own schema enum advertised.
- The three Traefik-controller validations no longer share error code `PANGOLIN-012`, so
  the code in a failed render identifies which condition tripped. `PANGOLIN-012` keeps the
  `deployment.installTraefikController=true` / `deployment.type` mismatch; the subchart
  conflicts move to `PANGOLIN-080` (`traefikController.deployment.enabled=false`) and
  `PANGOLIN-081` (`traefikController.providers.kubernetesCRD.enabled=false`). The messages
  themselves are unchanged.
- Explicit `false` and `0` now stick for `pangolin.config.app.telemetry.anonymous_usage`,
  `pangolin.config.app.notifications.*`, `pangolin.config.server.trust_proxy` and
  `pangolin.config.email.smtp_tls_reject_unauthorized`. `| default` collapsed them back
  onto the default, so telemetry could not be turned off.

#### Added

- The Pangolin 1.23-1.26 configuration surface: `server.trust_ips` and
  `server.custom_ip_header` (Badger's trusted proxies, Pangolin >= 1.26) and
  `offline_checker.*` (offline thresholds and check interval, Pangolin >= 1.25). Each is
  emitted only when set, so Pangolin's defaults apply otherwise.
- `traefik.runInGerbilPod` (default `true`). See the breaking change below.
- `controller.config.ingressClass` (default `traefik`) and
  `controller.config.resyncInterval` (default `10m`) for pangolin-kube-controller 0.1.0.
- `PANGOLIN-076` rejects `traefik.replicaCount > 1` while Traefik runs in the Gerbil Pod.

- `database.sqlite.persistence.*` is implemented: it renders a PVC and mounts the
  directory holding `database.sqlite.path` in both `multi` and `single` mode. The values
  existed and were documented but no template read them
  ([#25](https://github.com/fosrl/helm-charts/issues/25)).
- `networkPolicy.controller.egress.kubernetesApi.endpoints` accepts CIDR groups with
  their own port lists, covering both pre-DNAT (Service ClusterIP:443) and post-DNAT
  (node IP:6443) CNI behaviour.
- `PANGOLIN-067` fails the render when Kubernetes API egress is enabled with no
  destination configured.
- The Pangolin 1.22 configuration surface: `server.{ai_gateway_port, ai_gateway_override,
  badger_override, remote_headers.*, enable_ai_gateway_client_ip_header, maxmind_db_path,
  maxmind_asn_path}`, `flags.{disable_virtual_api_keys_ui, enable_acme_cert_sync,
  disable_private_http_placeholder}` and `traefik.{site_types, static_domains,
  rate_limit}`. Optional keys are emitted only when set so Pangolin's defaults apply.
- `pangolin.service.ports.aiGateway` (3005), exposed on the Service and the workload. The
  rendered `server.*_port` values now derive from these ports so they cannot drift.
- `networkPolicy.pangolin.ingress.aiGateway` grants the AI gateway port to the Traefik
  that terminates its routes and to nothing else. `fromTraefik` (default `true`) derives
  the peer from the topology - the chart-managed standalone Traefik, or the bundled
  subchart including a `namespaceSelector` when `traefikController.namespaceOverride`
  moves it - and `from` names an externally installed Traefik, which the chart cannot
  select. `deployment.mode=single` derives nothing: Traefik reaches the gateway over
  loopback there. In controller mode with an external Traefik, NOTES says at install time
  that the port has no source and what to set, instead of letting AI gateway routes time
  out silently.
- `gerbil.hostGateway.enabled`, a transitional opt-in mode that runs Gerbil with
  `hostNetwork` so tunnel routes land in the node network namespace, plus
  `traefik.colocateWithGerbil` to pin the chart-managed Traefik to that node and
  `networkPolicy.gerbil.hostGateway.nodeCIDRs` for the node-sourced NetworkPolicy rule.
  `PANGOLIN-071`..`075` reject the combinations that cannot work. This is a workaround,
  not the portable fix: [#20](https://github.com/fosrl/helm-charts/issues/20) stays open.
- `global.clusterDomain` for clusters that do not use `cluster.local`.

#### Changed

- Bumped Pangolin appVersion to `1.26.0`, Gerbil to `1.6.0`, pangolin-kube-controller to
  `0.1.0`, Badger to `v1.8.0` (permanent redirects need it), and the chart to `0.1.0`. The
  chart and the controller leave prerelease. pangolin-kube-controller 0.1.0 is required:
  earlier builds produced TraefikServices the API server stripped of their servers, and
  could not handle TCP/UDP, mTLS or redirects.
- **BREAKING (standalone, multi mode):** the chart-managed Traefik runs as a container in
  the Gerbil Pod instead of its own Deployment, so it shares Gerbil's network namespace
  and reaches tunnel backends; a separate Traefik Pod returned `502` for every
  tunnel-backed resource ([#20](https://github.com/fosrl/helm-charts/issues/20)). On
  upgrade the `<release>-pangolin-traefik` Deployment and its PDB are removed, the
  Traefik Service selects the Gerbil Pod, the Traefik ClusterRoleBinding moves to the
  Gerbil ServiceAccount, and the Gerbil egress NetworkPolicy is no longer rendered.
  Set `traefik.runInGerbilPod=false` to keep the previous layout. Controller mode is
  unaffected.
- Bumped the bundled Traefik chart to `42.4.1` and `images.traefik.tag` to `v3.7.19`, and
  the CloudNativePG charts to `cloudnative-pg` `0.29.2` / `cluster` `0.9.0`.
- `images.traefik.tag` moves from `v3.6.15` to `v3.7.13`. The v3.6 line is out of upstream
  security support, and the bundled Traefik chart already installs v3.7.13, so the two ways
  this chart can run Traefik no longer sit on different minors.
- **BREAKING:** `pangolin.config.gerbil.use_subdomain` is removed - Pangolin dropped it
  from its config schema, so the chart was emitting a key upstream no longer knows.
- **BREAKING:** the top-level `monitoring.*` tree and `runtime.hostNetwork` are removed.
  No template ever read either of them. The two removals fail differently on upgrade
  because the schema is strict at the root only: a leftover `monitoring:` block aborts
  `helm upgrade` with `at '': additional properties 'monitoring' not allowed`, while a
  leftover `runtime.hostNetwork` is accepted and does nothing. Delete both from your
  values file. If you need host networking for Gerbil, use `gerbil.hostGateway.*`.
- **BREAKING:** `database.sqlite.enabled` is removed. It was never read by any template;
  `database.mode=sqlite` is and remains the only switch.
- `networkPolicy.controller.egress.kubernetesApi.cidr` and
  `networkPolicy.kubernetesApiCIDRs` are deprecated in favour of `endpoints`. Both are
  still honoured and take precedence over `endpoints`, so an existing scoped allow-list
  is never widened by an upgrade.
- `networkPolicy.pangolin.externalIngress.next` defaults to `null` (derive from the
  dashboard route). An explicit boolean still wins.
- `networkPolicy.pangolin.externalIngress.aiGateway` stays `false`. It is the blanket
  switch, and a NetworkPolicy rule with no `from` is every source: turning it on to let
  Traefik through would hand every Pod in the cluster the model providers behind the
  gateway. Use `networkPolicy.pangolin.ingress.aiGateway` instead.
- The chart-managed Traefik (`deployment.type=standalone`) now receives Pangolin's
  generated configuration. It declares the Badger plugin in static configuration
  (`traefik.badger.*`), polls `/api/v1/traefik-config` over the HTTP provider
  (`traefik.config.httpProvider.*`), gets the RBAC its Kubernetes providers need, and is
  allowed through the chart's own NetworkPolicy to Pangolin's internal API. Without these
  the mode started healthy and served nothing Pangolin created.
- `deployment.installTraefikController=true` now installs a Traefik. The value and
  `traefikController` were documented as installing a bundled subchart, but `Chart.yaml`
  declared no such dependency, so both were inert. The official Traefik chart 41.5.0 is now
  an optional, pinned dependency gated on that switch. It ships three defaults the subchart
  cannot get right on its own: `nameOverride: traefik` (the alias would otherwise produce
  the invalid DNS-1123 name `<release>-traefikController`), `ingressClass.isDefaultClass:
  false` (an externally installed Traefik is a supported topology and two default
  IngressClasses are ambiguous), and the Badger plugin declaration. An externally installed
  Traefik remains fully supported and is unaffected while the switch stays `false`.

---

### 0.1.0-alpha.1 - 2026-05-11

#### Changed

- Bumped Pangolin chart version to `0.1.0-alpha.1` and app version to `1.18.3`.
- Updated Artifact Hub image references to Pangolin `1.18.3` (including PostgreSQL variant) for both Docker Hub and GHCR.

---

### 0.1.0-alpha.0 - 2026-05-08

#### Added

- Initial alpha release of the Pangolin Helm chart (`charts/pangolin`).

---

## Pangolin Node Chart (`charts/pangolin-node`)

### 0.1.1 - 2026-11-24

#### Added

- `values.schema.json`. Helm now validates values on install, upgrade and template, and
  rejects unknown keys, so a typo such as `confg.managed.id` fails instead of being
  ignored. `service.nodePorts.*` accept a string or an integer.

#### Fixed

- `artifacthub.io/signKey` names the key that signs releases
  (`020FEFE9F1112F53EEEFF45949B94CAFF38EB86E`). Its public key is in
  `https://charts.fossorial.io/pgp_keys.asc`.

### 0.1.0 - 2026-11-24

#### Added

- New chart for the Pangolin remote node: Pangolin Node `1.7.0`, Gerbil `1.6.0` and
  Traefik `v3.7.19` with Badger `v1.8.0`, run in one Pod like the docker-compose install.
  `/var/dynamic` and `/var/certificates` are emptyDirs shared by `pangolin-node` (writer)
  and `traefik` (read-only).
- `pangolin-node` runs as a native sidecar so Gerbil and Traefik start after its startup
  probe passes.
- Node credentials from values, from `config.managed.existingSecret` (merged into
  `config.yml` by an init container), or a complete `config.yml` from
  `config.existingSecret`.
- LoadBalancer, NodePort or ClusterIP Service, optional `hostPorts`, and a PVC for the
  Gerbil WireGuard key.
- Example values for EKS with an AWS NLB, including the health check override the
  UDP target groups need.

---

## Pangolin CLI Chart (`charts/pangolin-cli`)

### 0.3.0 - 2026-12-08

#### Changed

- Pangolin CLI `0.24.1`.

#### Added

- `global.extraEnvFrom` and `siteInstances[].extraEnvFrom` add `envFrom` sources (Secrets,
  ConfigMaps) to the site container. Global sources come first. Variables set through
  `env`, including `extraEnv`, take precedence.
- `siteInstances[].kubernetes.ownNamespace` watches only the namespace the instance is
  deployed to, with a `Role` there when `rbac.create` is true. `kubernetes.namespace` takes
  precedence when both are set.

### 0.2.0 - 2026-12-07

#### Changed

- Pangolin CLI `0.24.0`.

#### Added

- `siteInstances[].kubernetes.enabled` and `siteInstances[].kubernetes.namespace` let the
  site create Pangolin resources from `pangolin.*` annotations on Kubernetes Services, with
  the same RBAC and ServiceAccount token handling as the Newt chart. Needs
  Pangolin CLI `0.24.0` or newer.

### 0.1.1 - 2026-12-01

#### Fixed

- The `helm.sh/chart` label replaces `+` with `_`. Flux's `OCIRepository` appends the
  digest to the chart version as SemVer build metadata (`pangolin-cli-X.Y.Z+94756878f44a`),
  and Kubernetes rejected every object carrying that label
  ([#66](https://github.com/fosrl/helm-charts/issues/66)).

### 0.1.0 - 2026-11-18

#### Added

- New chart that runs Pangolin sites with the Pangolin CLI (`pangolin-cli up site`,
  image `docker.io/fosrl/pangolin-cli`, also `ghcr.io/fosrl/cli`). Each entry in
  `siteInstances` becomes a Deployment.
- The container command is always `pangolin-cli up site`. The image entrypoint is skipped
  because it runs `update-ca-certificates` under `set -e`, which exits 1 as uid 65534 on a
  read-only root filesystem, and it only reaches `up site` when both `SITE_ID` and
  `SITE_SECRET` are set.
- Site settings use `SITE_`-prefixed environment variables (`SITE_ID`, `SITE_SECRET`,
  `SITE_PROVISIONING_KEY`, `SITE_NAME`, `SITE_UDP_PROXY_IDLE_TIMEOUT`, `SITE_METRICS_*`,
  `SITE_ADMIN_ADDR`, `SITE_REGION`, `SITE_PPROF_ENABLED`), and the generated Secret uses
  the keys `SITE_ID` / `SITE_SECRET`.

---

## Newt Chart (`charts/newt`)

### 1.8.0 - 2026-12-08

#### Changed

- Newt `1.22.1`.

#### Added

- `global.extraEnvFrom` and `newtInstances[].extraEnvFrom` add `envFrom` sources (Secrets,
  ConfigMaps) to the Newt container, so variables such as those referenced as `${VAR}` in
  `pangolin.*` Service annotations can be loaded without patching the Deployment. Global
  sources come first. Variables set through `env`, including `extraEnv`, take precedence.
- `newtInstances[].kubernetes.ownNamespace` watches only the namespace the instance is
  deployed to. With `rbac.create: true` it gets a `Role` there and does not need
  `rbac.clusterRole`. `kubernetes.namespace` takes precedence when both are set. The chart
  passes the namespace as `KUBERNETES_NAMESPACE`, so it works with Newt `1.22.0`.

### 1.7.0 - 2026-12-07

#### Added

- `newtInstances[].kubernetes.enabled` and `newtInstances[].kubernetes.namespace` let Newt
  create Pangolin resources from `pangolin.*` annotations on Kubernetes Services. Needs
  Newt `1.22.0` or newer.
- With `rbac.create: true` the chart grants read access to Services for instances that
  use it: a `ClusterRole` with `rbac.clusterRole: true`, otherwise a `Role` in each
  watched namespace.
- Rendering fails when an instance watches all namespaces while `rbac.create` is true and
  `rbac.clusterRole` is false.

#### Changed

- Newt `1.22.0`.
- The ServiceAccount token is mounted for instances with `kubernetes.enabled`, regardless
  of `automountServiceAccountToken`.

### 1.6.1 - 2026-12-01

#### Fixed

- The `helm.sh/chart` label replaces `+` with `_`. Flux's `OCIRepository` appends the
  digest to the chart version as SemVer build metadata (`newt-X.Y.Z+94756878f44a`),
  and Kubernetes rejected every object carrying that label
  ([#66](https://github.com/fosrl/helm-charts/issues/66)).

### 1.6.0 - 2026-11-18

#### Fixed

- Enabling metrics now actually exposes them. The chart never emitted
  `NEWT_METRICS_PROMETHEUS_ENABLED`, the Service published 2112 while targeting 9090, and
  `newt.effectiveMetrics` returned Go's map-print form instead of JSON so the metrics
  container port was never declared and per-instance metrics overrides were inert
  ([#16](https://github.com/fosrl/helm-charts/issues/16)).
- `newtInstances[].resources` is honoured again. It was gated behind
  `allowGlobalOverride` while `global.resources` shipped non-empty, so the documented
  per-instance key was a no-op on every default install
  ([#23](https://github.com/fosrl/helm-charts/issues/23)).
- `newtInstances[].extraVolumes` / `extraVolumeMounts` no longer render stray bare list
  dashes ([#25](https://github.com/fosrl/helm-charts/issues/25)).
- `--secret-env=NEWT_SECRET` is no longer passed in `useCommandArgs` mode. No Newt release
  defines that flag, and Newt exits 2 on an unknown flag; it reads `NEWT_SECRET` from the
  environment, which the chart still injects.
- Newt health probes now get a writable `emptyDir` at the health file's directory. The
  default container runs with `readOnlyRootFilesystem: true`, so `global.health.enabled`
  previously produced probes for a file Newt could never create.
- `global.podDisruptionBudget.maxUnavailable` is now rendered, and `minAvailable: 0` is no
  longer discarded. Both were documented; only a hardcoded `minAvailable` was emitted.
- The Prometheus scrape annotation advertises the port Newt binds instead of the
  deprecated `metrics.port`.
- `pangolinEndpoint` no longer counts towards the "inline credentials must be set
  together" check. It is the server address and is needed in every auth mode, so
  provisioning-key installs (endpoint, no id/secret) always failed that check and could not
  render.

#### Added

- Per-instance `disableSSH`, `useNativeMainInterface` / `interfaceMain`, `preferEndpoint`,
  `udpProxyIdleTimeout` and `authDaemon.*`, covering the options Newt gained through
  1.16. `authDaemon.keySecretName`/`keySecretKey` reference the pre-shared key from a
  Secret; it is never inlined into the manifest.
- Per-instance `localEndpointInterfaces` (Newt 1.17.0). It limits the local endpoints
  Newt reports to Pangolin to the listed interfaces and renders as
  `LOCAL_ENDPOINT_INTERFACES` or `--local-endpoint-interfaces`. Empty keeps Newt's default
  of reporting every interface.

#### Changed

- `newtInstances[].useNativeMainInterface` and `useNativeInterface` now both require
  `global.nativeMode.enabled=true` and are rejected without it. `global.nativeMode.enabled`
  on its own no longer makes a Pod root and privileged: it is a permission gate, and an
  instance is only privileged when it also requests a native interface. If you relied on
  the gate alone to obtain privilege, set `useNativeInterface: true` on the instances that
  need it.
- `newtInstances[].preferEndpoint` now requires `useCommandArgs: true` and is rejected
  otherwise. Newt has no `PREFER_ENDPOINT` environment variable, so the default env path
  silently did nothing.
- `newtInstances[].updown.enabled=true` is rejected when `updown.script` does not name an
  entry in `global.updownScripts`. The chart used to mount a ConfigMap it never rendered,
  which left the Pod in `ContainerCreating` with no explanation.
- `global.resources` and `newtInstances[].resources` default to `{}`. The chart no longer
  imposes CPU or memory requests/limits, and the `resources` key is omitted entirely when
  both are empty so LimitRange and namespace defaults apply. Commented examples are
  provided in `values.yaml` ([#23](https://github.com/fosrl/helm-charts/issues/23)).
- The resources schema accepts an empty map, `null`, requests-only, limits-only,
  fractional CPU and extended resources. It previously typed every field as a bare string
  with a `^[0-9]+m?$` pattern, which rejected `null`.
- `global.metrics.adminAddr` is authoritative for the metrics port; the container port,
  Service `targetPort` and scrape annotation all derive from it. `global.metrics.port` is
  deprecated but still honoured as the listen port so existing values files are unchanged.
- Bumped Newt appVersion to `1.20.0` and the chart to `1.6.0`. Of the Newt releases since
  1.16.0, only 1.17.0 added a setting (`LOCAL_ENDPOINT_INTERFACES`). Newt 1.17.0 also
  accepts `SITE_*` aliases for the `NEWT_*` variables; the chart keeps emitting the
  `NEWT_*` names, which take precedence.
- Stopped emitting `ACCEPT_CLIENTS`, `KEEP_INTERFACE` and `GENERATE_AND_SAVE_KEY_TO` and
  their CLI flags. None exist in any Newt release this chart can select - `ACCEPT_CLIENTS`
  was replaced by `DISABLE_CLIENTS` in Newt 1.7.0 - so the binary already ignored them and
  removing them changes no behaviour. The values keys are kept: `acceptClients` still
  gates the client Service and NetworkPolicy rule, and the other two are documented as
  inert.

#### Removed

- **BREAKING:** the per-instance `<release>-<instance>-env` ConfigMap is no longer created.
  Nothing mounted it - `extraEnv` is and was rendered directly into the container - so it
  was a dead object holding a second copy of every value. Remove any external reference to it.

---

### 1.5.0 - 2026-05-11

#### Changed

- Bumped Newt chart version to `1.5.0` and app version to `1.12.5`.
- Updated Artifact Hub image references to Newt `1.12.5` for both Docker Hub and GHCR.

---

### 1.4.0 - 2026-05-08

#### Added

- Added support for namespace creation and Pod Security Admission labels, including per-instance namespace overrides.
- Added per-instance ServiceAccount override support (create/name/automount) when global override is enabled.
- Added `tests.enabled` controls (global and per-instance) to manage tester UDP port exposure.
- Added helper logic for effective namespace, namespace labels, PSA labels, tests enablement, and metrics admin port resolution.
- Added `auth.createSecret` and `auth.envVarsDirect` authentication modes for inline/development workflows.
- Added runtime NOTES warnings for insecure inline credential patterns.
- Added explicit namespace rendering for generated ConfigMaps, Services, Secrets, and ServiceAccounts in multi-namespace deployments.
- Added GHCR OCI publish step in release automation for packaged chart artifacts.

#### Changed

- Bumped Newt chart version to `1.4.0` and app version to `1.12.3`.
- Changed default RBAC behavior to least-privilege by setting `rbac.create=false`.
- Changed tester port behavior to disabled by default unless enabled via tests settings or legacy tester port config.
- Refactored Role/RoleBinding rendering to create one pair per unique effective namespace when `clusterRole=false`.
- Updated metrics defaults and behavior around `adminAddr` (default `:2112`), including metrics Service default port alignment.
- Increased default `revisionHistoryLimit` from `3` to `10`.
- Hardened release workflow for tag-driven releases, expanded permissions, and improved signing/publishing flow.

#### Fixed

- Fixed metrics env var rendering to avoid YAML block sequence errors.
- Fixed OTLP protocol enum usage to `http/protobuf`.
- Fixed container ports and Prometheus annotations to follow `adminAddr`-driven metrics exposure.
- Fixed NetworkPolicy tester ingress generation to avoid opening tester UDP rules when tester exposure is disabled.
- Fixed secret generation in create-secret mode to include endpoint/id/secret credentials consistently.
- Fixed auth validation for partial inline credentials and conflicting auth mode combinations.

#### Removed

- Removed implicit default RBAC creation; RBAC is now opt-in.
- Removed the broad all-env deployment test from active execution and retained it as a disabled fixture.

---

### 1.3.0 - 2026-04-12

#### Added

- Added support for Newt 1.11 provisioning via `NEWT_PROVISIONING_KEY` and `NEWT_NAME` (backward compatible with existing ID/secret installs).
- Added provisioning blueprint support via `PROVISIONING_BLUEPRINT_FILE`.
- Automatically generates ConfigMaps for provisioning blueprints.
- Added deployment-level validation for provisioning blueprint configuration.
- Added writable config persistence support using either `emptyDir` or an existing PVC.
- Automatically wires `CONFIG_FILE` for persistent configuration setups.
- Added optional pprof enablement via `NEWT_PPROF_ENABLED`.
- Added helm-unittest coverage for provisioning blueprint ConfigMap rendering.

#### Changed

- Updated documentation and examples for Newt 1.11.0, including upstream behavior notes.
- Updated helm-unittest assertions to current syntax (`exists` / `notExists`).
- Improved chart validation and cross-platform compatibility in CI workflows.

---

### 1.2.0 - 2026-03-03

#### Added

- Added development values file support for CI workflows.
- Added new configuration options:
  - `port`
  - `noCloud`
  - `disableClients`
  - `blueprintFile`
  - `enforceHcCert`
- Added enhanced metrics configuration options:
  - `adminAddr`
  - `asyncBytes`
  - `region`
  - `otlpEnabled`
- Added OpenTelemetry (OTEL) configuration support.
- Added split PEM mTLS support (`mode: pem`) with:
  - `TLS_CLIENT_CERT`
  - `TLS_CLIENT_KEY`
  - `TLS_CLIENT_CAS`
- Added Artifact Hub metadata annotations (support, documentation, links).
- Added Helm chart provenance signing support.
- Added resource requests and limits for test workloads.

#### Changed

- Reworked NetworkPolicy templates to consistently honor both:
  - `global.networkPolicy.*`
  - chart-local `networkPolicy.*`
- Reworked PodDisruptionBudget templates to consistently honor both:
  - `global.podDisruptionBudget.*`
  - chart-local `podDisruptionBudget.*`
- Improved test scripts for connection and readiness checks with better error handling.
- Updated documentation and examples for Newt 1.10.1.

#### Fixed

- Fixed JSON Schema generation failures caused by malformed `# @schema` annotations in `values.yaml`.
- Fixed Helm template parsing/runtime errors caused by corrupted helper templates (PR #12).
- Fixed versioning inconsistencies introduced by a previously merged change set (PR #12).
- Fixed metrics Service rendering when `global.metrics.service.enabled=true` by preserving root context across `range`.
- Fixed Helm test `ImagePullBackOff` by:
  - Updating default kubectl test image to `registry.k8s.io/kubectl`
  - Honoring `global.tests.image.*`
  - Resolving shell compatibility issues

---

### 1.1.0 - 2025-09-19

#### Changed

- Updated Kubernetes compatibility to `>=1.28.15-0`.
- Added and improved Artifact Hub metadata:
  - `source`
  - `homepage`
  - `documentation`
  - screenshot annotations

---

### 1.0.0 - 2025-09-13

#### Added

- Initial stable release of the Newt Helm chart (`charts/newt`).
