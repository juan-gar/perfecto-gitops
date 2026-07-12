# Runbook: add a tenant

Example: onboarding `team-bravo`.

1. **Boundary** — copy `tenants/team-alpha/` to `tenants/team-bravo/`,
   rename throughout (`project.yaml`: AppProject name, destination namespace
   `team-bravo`, description/owner).

2. **Fan-out** — copy `environments/<env>/tenants/team-alpha.yaml` to
   `team-bravo.yaml` in each env, rename, set its app list (may start empty:
   `elements: []` with a comment). Add both to each
   `environments/<env>/kustomization.yaml`:

   ```yaml
   - ../../tenants/team-bravo
   - tenants/team-bravo.yaml
   ```

3. **Argo CD RBAC** — in `bootstrap/argocd/values/common.yaml` add the
   tenant role block (get/sync on `team-bravo/*`) and the SSO group mapping;
   in `prod.yaml` add the read-only variant. This ships via the `argocd`
   Application — no restart needed.

4. **Cloud side** — nothing per-tenant in terraform by default (ESO's GSA
   reads all Secret Manager entries in the env project). If tenants need IAM
   isolation of their secrets, that's a per-tenant GSA + SecretStore — raise
   it as an ADR before building.

5. PR it. Review checklist: AppProject destinations are ONLY the tenant's
   namespace; `sourceRepos` is only this repo; no cluster resources beyond
   `Namespace` whitelisted.
