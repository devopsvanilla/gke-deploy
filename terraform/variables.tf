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

variable "github_owner" {
  description = "GitHub repository owner"
  type        = string
  default     = "devopsvanilla"
}

variable "github_repo_name" {
  description = "GitHub repository name"
  type        = string
  default     = "gke-deploy"
}

variable "app_secret_value" {
  description = "Initial secret payload value for app-hello-world-secret"
  type        = string
  default     = "hello-world-secret-value-v1"
  sensitive   = true
}

variable "pipeline_bucket_name" {
  description = "Nome do bucket GCS para artefatos de pipeline (Cloud Build / Cloud Deploy)"
  type        = string
  default     = "poc-terraform-ansible-pipeline-artifacts"
}



