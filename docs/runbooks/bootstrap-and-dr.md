# Runbook: bootstrap & Argo CD disaster recovery

## Fresh cluster bootstrap

Prereqs: cluster exists (`terraform/envs/<env>` applied), Secret Manager
entries `<env>-platform-*` created, kubectl context points at the target.

```
kubectl config use-context <env-cluster>
export GITOPS_REPO_TOKEN=<PAT with repo read>   # private repo only
./bootstrap/bootstrap.sh <env>
kubectl -n argocd get applications -w            # watch convergence
```

Expected convergence order: `root` → AppProjects → ApplicationSets →
`argocd` (adopts itself) / operators → `platform-config` (retries until CRDs
register — Degraded→Healthy flapping for a few minutes is normal) → ingress,
observability → tenant apps.

Post-bootstrap checks:

```
kubectl -n argocd get applications                          # all Synced/Healthy
kubectl get clustersecretstore gcp-secret-manager -o wide   # Ready=True (WI works)
kubectl -n team-alpha get externalsecret                    # SecretSynced
```

## Argo CD disaster recovery

Argo CD holds **no state that isn't in git or the cluster**: Applications,
projects and config all come from this repo; the only extras are the repo
credential (Secret Manager) and login sessions (disposable). Therefore:

- **Argo CD broken / namespace deleted**: re-run `bootstrap.sh <env>`.
  Existing workloads are untouched — Argo re-adopts them by tracking labels;
  no redeploy happens for in-sync resources.
- **Whole cluster lost**: `terraform apply` the env, re-run bootstrap, wait.
  Workload data (PVs) is the only thing needing separate backup/restore.
- **Bad Argo CD upgrade via git**: revert the version bump commit
  (`environments/<env>/platform.yaml` + `bootstrap/bootstrap.sh` pin);
  if Argo CD can no longer sync itself, re-run `bootstrap.sh` with the
  reverted checkout — it force-applies the pinned install over the broken one.

Do **not** hand-edit Argo CD ConfigMaps to fix an outage; `selfHeal` on the
`argocd` Application will revert you. Fix in git, or re-bootstrap.
