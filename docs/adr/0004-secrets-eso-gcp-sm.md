# ADR-0004: External Secrets Operator + GCP Secret Manager via Workload Identity

Status: accepted · Date: 2026-07-12

## Decision

All secret material lives in GCP Secret Manager, named `<env>-<tenant>-<app>`
(platform secrets use tenant `platform`). ESO syncs them into the clusters
through one `ClusterSecretStore` per cluster (`gcp-secret-manager`),
authenticated purely by Workload Identity — the store has **no `auth` block**;
the ESO controller's KSA is annotated with its per-env GSA. No SA keys, no
SealedSecrets, no secret values or ciphertext in git.

## Alternatives rejected

- *SealedSecrets*: ciphertext in git couples secret rotation to git history
  and cluster keys to DR; explicitly excluded by requirements.
- *Static SA keys for ESO*: a key in a Secret is a secret in the cluster
  bootstrap path; WI removes the category.

## Consequences

- Rotation happens in Secret Manager; ESO propagates within
  `refreshInterval` (1h default here).
- The one tolerated imperative secret is the repo credential created by
  `bootstrap.sh` (chicken-and-egg: ESO can't sync before Argo CD can read the
  repo). The ExternalSecret in `platform/argocd/config` adopts it post-boot.
- CI enforces the shape: any committed `kind: Secret` manifest fails the
  build; gitleaks scans for leaked values.
