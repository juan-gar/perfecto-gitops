# team-alpha

| | |
|---|---|
| Owner | team-alpha (`<PLACEHOLDER: slack channel / email>`) |
| Namespace | `team-alpha` (all clusters) |
| Argo CD project | `team-alpha` |
| Apps | `demo-api` (`apps/demo-api/`) |

- **Add an app**: create `apps/<name>/` (base + overlays), then add an element
  to the list generator in each `environments/<env>/tenants/team-alpha.yaml`
  you want it deployed to. See `docs/runbooks/add-an-app.md`.
- **Secrets**: create Secret Manager entries `<env>-team-alpha-<app>` in the
  matching GCP project; reference via `ExternalSecret` (copy the demo-api one).
- **Argo CD access**: `role:tenant-team-alpha` — get/sync in dev+staging,
  read-only in prod (see `bootstrap/argocd/values/`).
