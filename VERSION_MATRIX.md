# Kubernetes Version Matrix

This file tracks chart versions, default app versions, and related defaults for Kubernetes documentation pages.

## Newt (Site)

| Item | Value |
| --- | --- |
| Chart version | `1.8.0` |
| App version | `1.22.1` |
| Kubernetes version | `>=1.30.14-0` |
| Default image tag | `1.22.1` |

Sources:

- [Newt chart source](https://github.com/fosrl/helm-charts/tree/main/charts/newt)
- [Newt on Artifact Hub](https://artifacthub.io/packages/helm/fosrl/newt)

## Pangolin CLI (Site)

| Item | Value |
| --- | --- |
| Chart version | `0.3.0` |
| App version | `0.24.1` |
| Kubernetes version | `>=1.30.14-0` |
| Default image tag | `0.24.1` |

Sources:

- [Pangolin CLI chart source](https://github.com/fosrl/helm-charts/tree/main/charts/pangolin-cli)
- [Pangolin CLI on GitHub](https://github.com/fosrl/cli)

## Pangolin

| Item | Value |
| --- | --- |
| Chart version | `0.3.0` |
| App version | `1.28.1` |
| Kubernetes version | `>=1.30.14-0` |
| Pangolin default image tag | `1.28.1` |
| Pangolin PostgreSQL image tag | `postgresql-1.28.1` |
| pangolin-kube-controller tag | `0.1.0` |
| Gerbil tag | `1.6.0` |
| Traefik tag | `v3.7.19` |
| Badger plugin | `v1.8.0` |

The chart can run Traefik two ways and both are on the same minor. `images.traefik.tag`
is the chart-managed standalone Traefik; the bundled official Traefik chart
(`deployment.installTraefikController`) is pinned at `42.4.1`, whose appVersion is
`v3.7.19`. Keep them aligned: two minors means two sets of upstream fixes to track.

Sources:

- [Pangolin chart source](https://github.com/fosrl/helm-charts/tree/main/charts/pangolin)
- [Pangolin on Artifact Hub](https://artifacthub.io/packages/helm/fosrl/pangolin)

## Pangolin Node (remote node)

| Item | Value |
| --- | --- |
| Chart version | `0.1.1` |
| App version | `1.7.0` |
| Kubernetes version | `>=1.30.14-0` |
| Pangolin Node default image tag | `1.7.0` |
| Gerbil tag | `1.6.0` |
| Traefik tag | `v3.7.19` |
| Badger plugin | `v1.8.0` |

Sources:

- [Pangolin Node chart source](https://github.com/fosrl/helm-charts/tree/main/charts/pangolin-node)
- [Pangolin Node on GitHub](https://github.com/fosrl/pangolin-node)

## Component compatibility

Pangolin's components are released independently and carry hard minimum versions.
These are upstream requirements, not chart policy.

| Pangolin | Newt | Gerbil | Badger | Notes |
| --- | --- | --- | --- | --- |
| `>= 1.19.0` | `>= 1.13.0` | — | `>= v1.4.1` | Browser-based RDP/SSH/VNC and the SSH resource type. |
| `>= 1.22.0` | `>= 1.13.0` | `>= 1.5.0` | `>= v1.6.0` | AI gateway. Gerbil `1.5.0` is required only for **private** AI gateway resources. |
| `>= 1.28.0` | `>= 1.21.0` | — | — | CIDR aliases for private resources. Pangolin CLI sites need `0.24.0` or newer. |

Badger `v1.6.0`, `v1.6.1` and `v1.7.0` carry no behavioural difference. From the source
diff: `v1.6.0..v1.6.1` changes one character in a comment, and `v1.6.1..v1.7.0` changes
two README links, adds two doc comments, rewrites `stringOrDefault` into an equivalent
form and sets `version.Version` to `1.7.0` (`v1.6.1` still reported `1.6.0`). No claim is
made here about why the tags were cut - the commit messages do not say.

> [!IMPORTANT]
> Badger is a Traefik plugin, so it is loaded by your Traefik installation rather than by
> this chart. Upgrading Pangolin does not upgrade Badger — check its version in your
> Traefik static configuration when moving to Pangolin `1.22`.

Private AI gateway resources additionally require Pangolin clients released after
2026-08-19.
