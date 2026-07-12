# ADR-0003: Sync policy defaults and resource ordering

Status: accepted · Date: 2026-07-12

## Decision

- **dev/staging**: `automated` + `prune` + `selfHeal`.
- **prod**: `automated` + `selfHeal`, **`prune: false`** — PR-gated auto-sync.
  Merge to protected `main` is the approval; resource *deletion* additionally
  requires a human `argocd app sync --prune` after reviewing the diff.
- `selfHeal` everywhere: manual cluster edits are reverted, not tolerated.

We chose PR-gated auto-sync over fully manual prod syncs because manual syncs
reintroduce click-ops (unaudited timing, forgotten syncs, drift between git
and cluster) — exactly what GitOps removes.

## Ordering (the sharp edge, stated honestly)

`argocd.argoproj.io/sync-wave` orders resources **within one sync** only.
Our platform Applications sync independently, so waves do *not* guarantee
"ESO chart before ClusterSecretStore" or "cert-manager before ClusterIssuer"
across Applications. What actually guarantees convergence:

1. Charts and their CRs are **separate Applications** (`platform-charts` vs
   `platform-config`); config apps use `SkipDryRunOnMissingResource=true` +
   generous retry, so CRs simply retry until CRDs are registered.
2. The Application health check in `bootstrap/argocd/values/common.yaml`
   makes waves meaningful inside the root app (projects at wave -10 exist
   before the ApplicationSets referencing them).
3. `ServerSideApply=true` everywhere (kube-prometheus-stack CRDs exceed
   client-side annotation limits; better diffs elsewhere).

Wave annotations on generated Applications are kept as documentation of
intended order, not as a mechanism.
