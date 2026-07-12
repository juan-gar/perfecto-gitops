variable "project_id" {
  type = string
}

variable "name" {
  description = "GSA account id (max 30 chars)."
  type        = string
}

variable "roles" {
  description = "Project-level IAM roles granted to the GSA."
  type        = list(string)
}

variable "ksa_namespace" {
  type = string
}

variable "ksa_name" {
  type = string
}
