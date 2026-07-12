# dev environment — one state, one project, one cluster.
# staging/ and prod/ are intentionally near-copies: env isolation and an
# obvious diff surface beat module indirection here.

provider "google" {
  project = var.project_id
  region  = var.region
}

module "cluster" {
  source = "../../modules/gke-cluster"

  name                   = "perfecto-dev"
  project_id             = var.project_id
  region                 = var.region
  network                = var.network
  subnetwork             = var.subnetwork
  pods_range_name        = var.pods_range_name
  services_range_name    = var.services_range_name
  master_ipv4_cidr_block = var.master_ipv4_cidr_block
  authorized_networks    = var.authorized_networks

  machine_type = "e2-standard-4"
  min_nodes    = 1
  max_nodes    = 3
  # dev is rebuildable by design; see docs/runbooks/bootstrap-and-dr.md
  deletion_protection = false
}

# --- Workload Identity contract (see terraform/README.md) -------------------
# KSA names/namespaces must match serviceAccount settings in platform/ values.

module "wi_external_secrets" {
  source        = "../../modules/workload-identity"
  project_id    = var.project_id
  name          = "external-secrets"
  roles         = ["roles/secretmanager.secretAccessor"]
  ksa_namespace = "external-secrets"
  ksa_name      = "external-secrets"
}

module "wi_external_dns" {
  source        = "../../modules/workload-identity"
  project_id    = var.project_id
  name          = "external-dns"
  roles         = ["roles/dns.admin"]
  ksa_namespace = "external-dns"
  ksa_name      = "external-dns"
}
