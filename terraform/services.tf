# Artifact Registry Repository
resource "google_artifact_registry_repository" "hello_world_repo" {
  location      = var.region
  repository_id = var.artifact_repo_name
  description   = "Docker repository for Hello World application"
  format        = "DOCKER"

  depends_on = [google_project_service.services]
}

# Secret Manager Secret
resource "google_secret_manager_secret" "app_secret" {
  secret_id = "app-hello-world-secret"

  replication {
    auto {}
  }

  depends_on = [google_project_service.services]
}

resource "google_secret_manager_secret_version" "app_secret_initial" {
  secret      = google_secret_manager_secret.app_secret.id
  secret_data = var.app_secret_value
}


# Binary Authorization Policy
resource "google_binary_authorization_policy" "policy" {
  default_admission_rule {
    evaluation_mode  = "ALWAYS_ALLOW"
    enforcement_mode = "ENFORCED_BLOCK_AND_AUDIT_LOG"
  }

  depends_on = [google_project_service.services]
}

# Cloud Deploy Delivery Pipeline
resource "google_clouddeploy_delivery_pipeline" "pipeline" {
  name     = "hello-world-pipeline"
  location = var.region

  serial_pipeline {
    stages {
      target_id = "gke-target"
    }
  }

  depends_on = [google_project_service.services]
}

# Cloud Deploy Target
resource "google_clouddeploy_target" "gke_target" {
  name     = "gke-target"
  location = var.region

  gke {
    cluster = google_container_cluster.primary.id
  }

  depends_on = [google_container_cluster.primary]
}

# Service Account for Cloud Build & Cloud Deploy
resource "google_service_account" "pipeline_sa" {
  account_id   = "sa-gke-pipeline"
  display_name = "Service Account for CI/CD Pipelines"
}

# IAM Role bindings for pipeline Service Account
resource "google_project_iam_member" "artifact_writer" {
  project = var.project_id
  role    = "roles/artifactregistry.writer"
  member  = "serviceAccount:${google_service_account.pipeline_sa.email}"
}

resource "google_project_iam_member" "container_developer" {
  project = var.project_id
  role    = "roles/container.developer"
  member  = "serviceAccount:${google_service_account.pipeline_sa.email}"
}

resource "google_project_iam_member" "clouddeploy_job_runner" {
  project = var.project_id
  role    = "roles/clouddeploy.jobRunner"
  member  = "serviceAccount:${google_service_account.pipeline_sa.email}"
}

resource "google_project_iam_member" "pipeline_sa_clouddeploy_releaser" {
  project = var.project_id
  role    = "roles/clouddeploy.releaser"
  member  = "serviceAccount:${google_service_account.pipeline_sa.email}"
}

resource "google_project_iam_member" "pipeline_sa_log_writer" {
  project = var.project_id
  role    = "roles/logging.logWriter"
  member  = "serviceAccount:${google_service_account.pipeline_sa.email}"
}

resource "google_project_iam_member" "pipeline_sa_storage_admin" {
  project = var.project_id
  role    = "roles/storage.admin"
  member  = "serviceAccount:${google_service_account.pipeline_sa.email}"
}

resource "google_project_iam_member" "pipeline_sa_storage_viewer" {
  project = var.project_id
  role    = "roles/storage.objectViewer"
  member  = "serviceAccount:${google_service_account.pipeline_sa.email}"
}

resource "google_project_iam_member" "pipeline_sa_act_as" {
  project = var.project_id
  role    = "roles/iam.serviceAccountUser"
  member  = "serviceAccount:${google_service_account.pipeline_sa.email}"
}

# Data source for Project Number
data "google_project" "project" {
  project_id = var.project_id
}

# Grant required roles to Compute SA for Cloud Build & Deploy execution
resource "google_project_iam_member" "compute_sa_storage_admin" {
  project = var.project_id
  role    = "roles/storage.admin"
  member  = "serviceAccount:${data.google_project.project.number}-compute@developer.gserviceaccount.com"
}
resource "google_project_iam_member" "compute_sa_storage_viewer" {
  project = var.project_id
  role    = "roles/storage.objectViewer"
  member  = "serviceAccount:${data.google_project.project.number}-compute@developer.gserviceaccount.com"
}

resource "google_project_iam_member" "compute_sa_artifact_writer" {
  project = var.project_id
  role    = "roles/artifactregistry.writer"
  member  = "serviceAccount:${data.google_project.project.number}-compute@developer.gserviceaccount.com"
}

resource "google_project_iam_member" "compute_sa_log_writer" {
  project = var.project_id
  role    = "roles/logging.logWriter"
  member  = "serviceAccount:${data.google_project.project.number}-compute@developer.gserviceaccount.com"
}

resource "google_project_iam_member" "compute_sa_clouddeploy_releaser" {
  project = var.project_id
  role    = "roles/clouddeploy.releaser"
  member  = "serviceAccount:${data.google_project.project.number}-compute@developer.gserviceaccount.com"
}

resource "google_project_iam_member" "compute_sa_container_developer" {
  project = var.project_id
  role    = "roles/container.developer"
  member  = "serviceAccount:${data.google_project.project.number}-compute@developer.gserviceaccount.com"
}

resource "google_project_iam_member" "compute_sa_clouddeploy_job_runner" {
  project = var.project_id
  role    = "roles/clouddeploy.jobRunner"
  member  = "serviceAccount:${data.google_project.project.number}-compute@developer.gserviceaccount.com"
}

resource "google_project_iam_member" "compute_sa_act_as" {
  project = var.project_id
  role    = "roles/iam.serviceAccountUser"
  member  = "serviceAccount:${data.google_project.project.number}-compute@developer.gserviceaccount.com"
}

# Secret Manager access for Cloud Build Service Agent (Required for Cloud Build v2 GitHub Connections)
resource "google_project_iam_member" "cloudbuild_sa_secret_admin" {
  project = var.project_id
  role    = "roles/secretmanager.admin"
  member  = "serviceAccount:service-${data.google_project.project.number}@gcp-sa-cloudbuild.iam.gserviceaccount.com"
}


# Org Policy: Allow VM External IP Access
resource "google_project_organization_policy" "allow_external_ips" {
  project    = var.project_id
  constraint = "constraints/compute.vmExternalIpAccess"

  list_policy {
    allow {
      all = true
    }
  }
}

# GCS Storage Bucket for Pipeline Artifacts (Cloud Build & Cloud Deploy staging)
resource "google_storage_bucket" "pipeline_artifacts" {
  name                        = var.pipeline_bucket_name
  location                    = var.region
  force_destroy               = true
  uniform_bucket_level_access = true

  depends_on = [google_project_service.services]
}

# Cloud Build Trigger (Automatic CI/CD pipeline execution on git push)
resource "google_cloudbuild_trigger" "app_deploy_trigger" {
  name            = "hello-world-trigger"
  description     = "Dispara automaticamente a esteira DevSecOps ao submeter commits no repositório"
  location        = var.region
  filename        = "pipelines/cloudbuild.yaml"
  service_account = google_service_account.pipeline_sa.id

  included_files = [
    "app/**",
    "helm/**",
    "pipelines/**",
    "skaffold.yaml"
  ]

  repository_event_config {
    repository = "projects/${var.project_id}/locations/${var.region}/connections/github-conn/repositories/gke-deploy"
    push {
      branch = "^(main|master)$"
    }
  }

  substitutions = {
    _TAG             = "v1.0.0"
    _PIPELINE_BUCKET = google_storage_bucket.pipeline_artifacts.name
  }

  depends_on = [
    google_project_service.services,
    google_storage_bucket.pipeline_artifacts
  ]
}





