# Runbook: add an app

Example: tenant `team-alpha` adds app `billing-api`.

1. **Manifests** — copy the shape of `apps/demo-api/`:

   ```
   apps/billing-api/
   ├── base/            # deployment, service, ingress, external-secret, kustomization
   └── overlays/{dev,staging,prod}/
   ```

   Keep the standard labels in `base/kustomization.yaml` (Kyverno enforces
   them) and pin the image tag in each overlay. Requests + memory limit and
   non-root securityContext are also enforced — copy demo-api's deployment
   rather than starting bare.

2. **Secrets** — create Secret Manager entries in each env's GCP project:
   `dev-team-alpha-billing-api`, `staging-...`, `prod-...` (JSON object of
   key/values). Reference via the ExternalSecret patch in each overlay.

3. **Deploy** — add one element per env you want it in, to
   `environments/<env>/tenants/team-alpha.yaml`:

   ```yaml
   - app: billing-api
   ```

   Start with dev only; add staging/prod elements as it stabilizes. This
   element list is the deploy inventory — no directory is deployed implicitly.

4. **Validate locally**, then PR:

   ```
   ./scripts/kustomize-build-all.sh
   ```

   Merge to `main` deploys wherever you added elements. Image Updater will
   start tracking new semver tags for the dev overlay automatically (the
   annotation template in dev's ApplicationSet covers every element).
