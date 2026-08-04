# Workspace AGENTS.md

This project-scoped AGENTS.md rule file enforces standards for GKE, Helm, Terraform, and GCP DevSecOps infrastructure.

Refer to the main [AGENTS.md](file:///Ubuntu-24.04/home/devopsvanilla/_prj/devopsvanilla/gke-deploy/AGENTS.md) for full standard operating procedures, official documentation reference mandates, architectural standards, and workflow rules.

## Key Rules:
1. **Always Consult Official Documentation**: Kubernetes, Helm, Terraform GCP Provider, and Google Cloud documentation must be consulted for accurate API versions and configuration specs.
2. **Plan First, Then Execute**: Present a detailed Implementation Plan to the user. Once approved, execute and test autonomously without prompting for confirmation on each command.
3. **Explored GCP Stack Integrations**:
   - GKE Cluster (via Terraform with Workload Identity)
   - Hello World App (Helm chart)
   - Cloud Build (CI build, scan, attest, render)
   - Artifact Registry (Container images)
   - Artifact Analysis (Vulnerability scanning)
   - Binary Authorization (Image attestation validation)
   - Cloud Deploy (Progressive CD rollout)
   - Secret Manager (Secrets storage & pod mounting)
   - Cloud Logging & Cloud Monitoring (Observability & alerting)
