#!/usr/bin/env bash
# Bootstrap Argo CD onto a fresh cluster, then hand control to git.
#
# Usage:   ./bootstrap.sh <dev|staging|prod>
# Prereqs: kubectl context pointing at the TARGET cluster; helm 3.x.
#
# This is the only imperative step in the repo. Sequence:
#   1. helm template + kubectl apply Argo CD (pinned version)
#   2. (optional) one-time repo credential secret
#   3. apply the root app-of-apps -> everything else reconciles from git
#
# Rationale: `helm template | kubectl apply` instead of `helm install` so no
# Helm release metadata exists to fight over when the in-cluster `argocd`
# Application (environments/<env>/platform.yaml) adopts these resources and
# takes over upgrades. Argo CD manages itself from that point on.
set -euo pipefail

ENV="${1:?usage: bootstrap.sh <dev|staging|prod>}"
[[ "$ENV" =~ ^(dev|staging|prod)$ ]] || { echo "unknown env: ${ENV}" >&2; exit 1; }

# KEEP IN SYNC with the `argocd` element in environments/<env>/platform.yaml.
# After bootstrap, that Application owns upgrades; this pin only matters for
# day-0 install and disaster recovery.
ARGOCD_CHART_VERSION="8.5.4"

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo ">>> kubectl context: $(kubectl config current-context)"
read -r -p ">>> Bootstrap '${ENV}' onto this cluster? [y/N] " ok
[[ "${ok}" == "y" ]] || exit 1

kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -

helm repo add argo https://argoproj.github.io/argo-helm --force-update
helm template argocd argo/argo-cd \
  --version "${ARGOCD_CHART_VERSION}" \
  --namespace argocd \
  --include-crds \
  -f "${REPO_ROOT}/bootstrap/argocd/values/common.yaml" \
  -f "${REPO_ROOT}/bootstrap/argocd/values/${ENV}.yaml" \
  | kubectl apply --server-side --force-conflicts -n argocd -f -

kubectl -n argocd rollout status deploy/argocd-repo-server --timeout=300s
kubectl -n argocd rollout status deploy/argocd-server --timeout=300s

# One-time repo credential (only needed while the repo is private). Never
# commit this token. After ESO is running, the ExternalSecret in
# platform/argocd/config replaces this secret and owns it from then on.
if [[ -n "${GITOPS_REPO_TOKEN:-}" ]]; then
  kubectl -n argocd apply -f - <<EOF
apiVersion: v1
kind: Secret
metadata:
  name: repo-perfecto-gitops
  namespace: argocd
  labels:
    argocd.argoproj.io/secret-type: repository
stringData:
  type: git
  url: https://github.com/juan-gar/perfecto-gitops.git
  username: git
  password: ${GITOPS_REPO_TOKEN}
EOF
else
  echo ">>> GITOPS_REPO_TOKEN not set; skipping repo credential (fine for a public repo)."
fi

# Root app-of-apps: from here on, git drives the cluster.
kubectl apply -n argocd -f "${REPO_ROOT}/bootstrap/root-app/${ENV}.yaml"

echo ">>> Bootstrap complete."
echo ">>> Watch reconciliation: kubectl -n argocd get applications -w"
