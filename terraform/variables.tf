variable "project_id" {
  description = "The GCP Project ID"
  type        = string
  default     = "poc-terraform-ansible"
}

variable "region" {
  description = "The GCP Region for resources"
  type        = string
  default     = "us-central1"
}

variable "cluster_name" {
  description = "GKE Cluster Name"
  type        = string
  default     = "gke-devsecops-cluster"
}

variable "artifact_repo_name" {
  description = "Artifact Registry repository name"
  type        = string
  default     = "hello-world-repo"
}
