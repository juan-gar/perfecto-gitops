# ADR-0001: Separate GKE cluster per environment, one Argo CD per cluster

Status: accepted · Date: 2026-07-12

## Decision

Three clusters (dev/staging/prod), each running its own Argo CD instance that
manages only the local cluster (`https://kubernetes.default.svc`).

## Context & alternatives

- *Single cluster, namespace+AppProject isolation per env*: cheaper, one
  bootstrap — but env isolation degrades to RBAC-only, a cluster upgrade hits
  all envs at once, and CRD version skew between envs is impossible.
- *Central Argo CD managing all clusters*: one pane of glass, but the
  management cluster holds prod credentials; compromise there = prod
  compromise, and its outage blinds all envs.

## Consequences

- Blast radius of any cluster/Argo failure is one env; no cross-cluster creds
  exist anywhere.
- Cluster upgrades rehearse through dev → staging → prod naturally.
- Cost: 3 control planes, 3 bootstraps (mitigated by one parameterized
  script), no single UI across envs (mitigated by env-suffixed Argo CD
  hostnames).
