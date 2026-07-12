# charts/

In-house Helm charts, if we ever need one. Empty on purpose: our own
workloads are plain kustomize (`apps/`), third-party software comes from
upstream chart repos pinned in `environments/*/platform.yaml`.

A chart belongs here only when something needs real templating logic that
kustomize overlays can't express (e.g. a reusable chart consumed by several
tenants with wildly different values). Add it, then reference it from an
ApplicationSet with `repoURL` pointing at this repo and `path: charts/<name>`
— and add `helm lint`/`helm template` coverage for it in
`.github/workflows/validate.yaml`.
