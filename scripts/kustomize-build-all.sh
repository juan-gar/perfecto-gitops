#!/usr/bin/env bash
# Render every kustomize root (bases are excluded — they're only built through
# overlays) into rendered/kustomize/, one file per root. CI feeds the output
# to kubeconform and the kyverno CLI; also handy locally before a PR.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${1:-${REPO_ROOT}/rendered/kustomize}"
mkdir -p "${OUT}"

build() {
  if command -v kustomize > /dev/null; then
    kustomize build "$1"
  else
    kubectl kustomize "$1"
  fi
}

cd "${REPO_ROOT}"
find . -name kustomization.yaml -not -path './.git/*' -not -path './rendered/*' \
  | sort | while IFS= read -r f; do
    dir="$(dirname "${f#./}")"
    case "${dir}" in */base) continue ;; esac
    out_name="$(echo "${dir}" | tr '/' '-')"
    echo ">>> ${dir}"
    build "${dir}" > "${OUT}/${out_name}.yaml"
  done

echo "Rendered $(ls "${OUT}" | wc -l) roots into ${OUT}"
