output "gke_cluster_name" {
  description = "GKE Cluster Name"
  value       = google_container_cluster.primary.name
}

output "gke_cluster_endpoint" {
  description = "GKE Cluster Control Plane Endpoint"
  value       = google_container_cluster.primary.endpoint
}

output "artifact_registry_repo" {
  description = "Artifact Registry Repository URL"
  value       = "${var.region}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.hello_world_repo.repository_id}"
}

output "get_credentials_command" {
  description = "Command to configure kubectl credentials"
  value       = "gcloud container clusters get-credentials ${google_container_cluster.primary.name} --region ${var.region} --project ${var.project_id}"
}

output "pipeline_artifacts_bucket" {
  description = "Bucket GCS para artefatos e staging do pipeline"
  value       = google_storage_bucket.pipeline_artifacts.name
}

