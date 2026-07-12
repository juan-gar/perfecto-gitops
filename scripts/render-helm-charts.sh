#!/usr/bin/env bash
# helm-template every chart+values combination exactly as Argo CD will render
# it, by reading the platform-charts ApplicationSet of each env. Single source
# of truth: chart/version/values live only in environments/<env>/platform.yaml
# — this script never needs updating when components change.
# Requires: helm, yq (mikefarah v4).
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${1:-${REPO_ROOT}/rendered/helm}"
mkdir -p "${OUT}"
cd "${REPO_ROOT}"

for appset in environments/*/platform.yaml; do
  env="$(basename "$(dirname "${appset}")")"
  len="$(yq '.spec.generators[0].list.elements | length' "${appset}")"
  for ((i = 0; i < len; i++)); do
    name="$(yq ".spec.generators[0].list.elements[$i].name" "${appset}")"
    namespace="$(yq ".spec.generators[0].list.elements[$i].namespace" "${appset}")"
    repo="$(yq ".spec.generators[0].list.elements[$i].repoURL" "${appset}")"
    chart="$(yq ".spec.generators[0].list.elements[$i].chart" "${appset}")"
    version="$(yq ".spec.generators[0].list.elements[$i].version" "${appset}")"
    values_dir="$(yq ".spec.generators[0].list.elements[$i].valuesDir" "${appset}")"

    args=(-f "${values_dir}/values/common.yaml")
    # Mirrors ignoreMissingValueFiles: true in the ApplicationSet template.
    [[ -f "${values_dir}/values/${env}.yaml" ]] && args+=(-f "${values_dir}/values/${env}.yaml")

    echo ">>> ${env}/${name} (${chart}@${version})"
    helm template "${name}" "${chart}" \
      --repo "${repo}" \
      --version "${version}" \
      --namespace "${namespace}" \
      --include-crds \
      "${args[@]}" > "${OUT}/${env}-${name}.yaml"
  done
done

echo "Rendered helm output into ${OUT}"
