# bootstrap/

Day-0 path for a fresh cluster. Everything here is applied exactly once per
cluster; from then on git drives the cluster through the root app.

```
kubectl config use-context <env-cluster>   # point at the right cluster!
export GITOPS_REPO_TOKEN=...               # only if the repo is private
./bootstrap.sh <dev|staging|prod>
```

What it does, in order:

1. `helm template | kubectl apply` Argo CD (pinned chart version) into the
   `argocd` namespace. Not `helm install` — no Helm release metadata means a
   clean handover when the in-cluster `argocd` Application (defined in
   `environments/<env>/platform.yaml`, same values files) adopts these
   resources and owns upgrades from then on.
2. Optionally creates the git repo credential secret from
   `$GITOPS_REPO_TOKEN`. This is the single tolerated imperative secret; the
   ExternalSecret in `platform/argocd/config` takes ownership of it once ESO
   is running.
3. Applies `root-app/<env>.yaml` — the app-of-apps pointing at
   `environments/<env>/`.

Full runbook (including disaster recovery): `docs/runbooks/bootstrap-and-dr.md`.
