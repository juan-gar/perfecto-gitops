# ADR-0006: Terraform lives in this repo, lifecycle-separated

Status: accepted · Date: 2026-07-12

## Decision

`terraform/` (GKE clusters + Workload Identity plumbing) lives in this repo
but as a fully independent tree: separate state per env, its own CI job
(fmt/validate only), nothing under it read by Argo CD and nothing outside it
read by Terraform. Default recommendation was a separate infra repo; keeping
it here was chosen to co-locate the WI contract with its consumers.

## The contract

The only coupling is documented in `terraform/README.md`: KSA↔GSA names for
ESO and external-dns, and the Secret Manager naming scheme. A change to
either side must update the other **in the same PR** — that reviewability is
the main argument for co-location.

## Consequences

- One PR can change a GSA and the values file that references it, atomically
  reviewed.
- Discipline required: no Terraform `kubernetes_*`/`helm_*` resources, ever —
  cluster objects belong to Argo CD. CI does not run plan/apply; that needs
  its own pipeline (Atlantis/TFC) with GCP credentials this repo's CI
  deliberately doesn't hold.
