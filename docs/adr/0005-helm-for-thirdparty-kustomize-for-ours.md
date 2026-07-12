# ADR-0005: Helm for third-party software, kustomize for our own manifests

Status: accepted · Date: 2026-07-12

## Decision

Third-party components are consumed as upstream Helm charts (pinned versions,
values in this repo, rendered natively by Argo CD via multi-source
Applications). Our own workloads are plain kustomize bases with per-env
overlays. No Helm-inside-kustomize (`helmCharts:` inflation) and no wrapping
our apps in charts.

## Rationale

- Upstream charts are the supported packaging of their projects; re-templating
  them in kustomize means maintaining someone else's surface area.
- Our own manifests don't need templating logic — overlays express the actual
  per-env differences (tag, host, replicas, secret key) as reviewable patches.
- Helm-inside-kustomize requires enabling the kustomize Helm plugin in Argo CD
  and makes CI rendering diverge from Argo rendering; Argo's native per-source
  support does the same job without the extra machinery.

## Consequences

- The multi-source (`ref: values`) pattern keeps chart values in-repo while
  charts come from upstream — one values file per env per component.
- If real templating needs ever appear for in-house software, an in-house
  chart goes to `charts/` (see charts/README.md) rather than bending overlays.
