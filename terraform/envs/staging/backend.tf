terraform {
  backend "gcs" {
    bucket = "PLACEHOLDER-tf-state-bucket" # <PLACEHOLDER: GCS state bucket>
    prefix = "perfecto-gitops/staging"
  }
}
