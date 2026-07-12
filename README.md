# perfecto-gitops

Declarative source of truth for three GKE clusters (`dev`, `staging`, `prod`),
reconciled by one Argo CD instance **per cluster**. Merge to `main` is the
deploy mechanism; nothing is ever `kubectl apply`'d by hand except the
one-time bootstrap.

```
bootstrap/     Argo CD install path + per-cluster root app-of-apps
terraform/     GKE + Workload Identity (independent lifecycle — see terraform/README.md)
platform/      cluster-wide components: values per env + operator config (kustomize)
environments/  what each cluster runs: AppProjects + ApplicationSets per env
tenants/       per-tenant AppProject boundaries + tenant docs
apps/          workloads: kustomize base + dev/staging/prod overlays
charts/        in-house Helm charts (none yet — see charts/README.md)
scripts/       local render/validation helpers (same ones CI runs)
docs/          ADRs + runbooks
```

How a cluster is wired: `bootstrap/root-app/<env>.yaml` → `environments/<env>/`
→ `platform-charts` + `platform-config` ApplicationSets (platform) and one
ApplicationSet per tenant (workloads). Chart versions are pinned in the
ApplicationSets; image tags are pinned in the app overlays.

## Bootstrap a cluster

```
kubectl config use-context <env-cluster>
export GITOPS_REPO_TOKEN=<PAT>        # only while the repo is private
./bootstrap/bootstrap.sh <dev|staging|prod>
```

Details and disaster recovery: `docs/runbooks/bootstrap-and-dr.md`.

## Promotion flow (dev → staging → prod)

1. CI pushes a new image tag to Dockerhub. Argo CD **Image Updater** (dev
   cluster only) commits the tag bump to `apps/<app>/overlays/dev/` — dev
   deploys itself.
2. **Promote to staging**: PR copying the tag from the dev overlay to the
   staging overlay. Merge = deploy.
3. **Promote to prod**: same PR shape against the prod overlay, gated by
   branch protection / CODEOWNERS on `apps/*/overlays/prod/`.

Prod is deliberately harder: automated pruning is off everywhere in prod
(deletes need a human `argocd app sync --prune` after reviewing), Kyverno
policies enforce (audit-only in dev), and tenant roles are read-only in the
prod Argo CD.

There is no `kubectl edit` path: `selfHeal: true` reverts manual drift in
every env.

## Add an app / add a tenant

Walkthroughs: `docs/runbooks/add-an-app.md` and `docs/runbooks/add-a-tenant.md`.

## Secrets

No secret material in git — ever (CI enforces the manifest shape and scans
for leaked values). Secrets live in GCP Secret Manager, named
`<env>-<tenant>-<app>`; External Secrets Operator syncs them through the
`gcp-secret-manager` ClusterSecretStore using Workload Identity (no SA keys).
See ADR-0004.

## Conventions

- **Labels** (enforced by Kyverno): `app.kubernetes.io/name`,
  `app.kubernetes.io/part-of`, `perfecto.io/environment`,
  `perfecto.io/tenant`, `perfecto.io/owner`.
- **Helm for third-party, kustomize for our own.** Never Helm-inside-kustomize;
  Argo CD renders each Application natively (ADR-0005).
- **Everything pinned** — chart versions in `environments/*/platform.yaml`,
  image tags in overlays, tool versions in CI. Renovate + Image Updater own
  the bumps.
- **Validation**: `./scripts/kustomize-build-all.sh` and
  `./scripts/render-helm-charts.sh` locally; CI runs the same plus
  kubeconform, kyverno, gitleaks, yamllint and terraform checks.

## Decisions

Short ADRs in `docs/adr/`: cluster-per-env topology (0001), app-of-apps +
ApplicationSets (0002), sync policy & ordering (0003), secrets (0004),
templating split (0005), terraform-in-repo (0006).
