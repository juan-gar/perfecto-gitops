# terraform/

Cloud-side prerequisites for the GitOps layer: GKE clusters (one per env) and
the Workload Identity plumbing that the in-cluster controllers depend on.

**Independent lifecycle.** Nothing under `terraform/` is read by Argo CD, and
nothing under the rest of the repo is read by Terraform. The two trees meet
only at a documented contract (below). CI runs `terraform fmt/validate` here
but a plan/apply pipeline (Atlantis, TFC, plain CI with a GCS backend) is
deliberately out of scope for this repo's Argo-side CI.

```
terraform/
├── modules/
│   ├── gke-cluster/         # regional GKE, Workload Identity, release channel
│   └── workload-identity/   # GSA + IAM roles + KSA binding, one per controller
└── envs/
    ├── dev/                 # one state per env — blast radius isolation
    ├── staging/
    └── prod/
```

## The contract with the GitOps layer

Terraform guarantees, per environment:

| What | Consumed by |
|---|---|
| GKE cluster with Workload Identity enabled | everything |
| GSA `external-secrets@<project>` with `roles/secretmanager.secretAccessor`, bound to KSA `external-secrets/external-secrets` | `platform/external-secrets` (ClusterSecretStore uses ADC — no auth block, no keys) |
| GSA `external-dns@<project>` with `roles/dns.admin`, bound to KSA `external-dns/external-dns` | `platform/external-dns` |
| Secrets in GCP Secret Manager named `<env>-<tenant>-<app>-<key>` | every `ExternalSecret` |

No SA keys are ever created (`disable service account key creation` org policy
recommended). If a KSA/GSA name changes here, the matching
`serviceAccount.annotations` in `platform/*/values/<env>.yaml` must change in
the same PR.

## Usage

```
cd envs/dev
cp terraform.tfvars.example terraform.tfvars   # fill in, never commit
terraform init && terraform plan
```
