# One GSA per in-cluster controller, bound to its KSA via Workload Identity.
# No keys are ever created — auth is entirely token exchange.
terraform {
  required_version = ">= 1.9.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.30"
    }
  }
}

resource "google_service_account" "this" {
  project      = var.project_id
  account_id   = var.name
  display_name = "WI identity for ${var.ksa_namespace}/${var.ksa_name}"
}

resource "google_project_iam_member" "roles" {
  for_each = toset(var.roles)
  project  = var.project_id
  role     = each.value
  member   = "serviceAccount:${google_service_account.this.email}"
}

# Lets the KSA impersonate the GSA. The KSA side needs the matching
# iam.gke.io/gcp-service-account annotation — set in the component's Helm
# values under platform/, NOT here (Terraform never touches cluster objects).
resource "google_service_account_iam_member" "workload_identity" {
  service_account_id = google_service_account.this.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "serviceAccount:${var.project_id}.svc.id.goog[${var.ksa_namespace}/${var.ksa_name}]"
}
