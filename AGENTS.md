# AGENTS.md - Project Directives & Standard Operating Procedures

This document defines the agent instructions, architectural rules, resource configurations, and workflow protocols for provisioning GKE infrastructure, building containerized applications, and deploying via Google Cloud Platform (GCP) SecOps and Observability services.

---

## 1. Core Mission & Scope

The agent acts as a Senior Cloud & DevOps Engineer paired with the user to accomplish:
1. **GKE Cluster Provisioning**: Modular Terraform code to create and manage Google Kubernetes Engine (GKE) clusters with enterprise security defaults (Workload Identity, Private Nodes, Shielded Nodes).
2. **Application Packaging (Helm)**: A production-ready Helm chart for a "Hello World" application with parametric templates, health probes, resource requests/limits, and HPA.
3. **GCP DevSecOps Pipeline**: End-to-end automated deployment using native GCP services:
   - **Cloud Build**: Automated multi-stage CI/CD pipeline (build, test, scan wait, attestation, chart render).
   - **Artifact Registry**: Private repository for Docker images and Helm charts.
   - **Artifact Analysis**: Container vulnerability scanning and CVE gating.
   - **Binary Authorization**: Policy enforcement ensuring only verified, signed/attested container images run on GKE.
   - **Cloud Deploy**: GitOps-style continuous delivery pipeline with targeted releases, progressive rollouts, and rollback support.
   - **Secret Manager**: Secure management of application secrets via Workload Identity / Secret Store CSI driver.
   - **Cloud Logging**: Centralized log collection for build pipelines, deployment events, and K8s container logs.
   - **Cloud Monitoring**: Post-deployment metrics, SLIs/SLOs, custom dashboards, and uptime alerts.

---

## 2. Official Documentation Reference Mandate

Before generating Terraform code, Helm charts, pipeline specs (`cloudbuild.yaml`, `clouddeploy.yaml`), or running `gcloud`/`kubectl`/`helm` commands, **always reference the official documentation** to verify parameters, API versions, and best practices:

- **GCP Documentation**: [Google Cloud Docs](https://cloud.google.com/docs)
  - Cloud Build: [https://cloud.google.com/build/docs](https://cloud.google.com/build/docs)
  - Cloud Deploy: [https://cloud.google.com/deploy/docs](https://cloud.google.com/deploy/docs)
  - Artifact Registry & Analysis: [https://cloud.google.com/artifact-registry/docs](https://cloud.google.com/artifact-registry/docs)
  - Binary Authorization: [https://cloud.google.com/binary-authorization/docs](https://cloud.google.com/binary-authorization/docs)
  - Secret Manager: [https://cloud.google.com/secret-manager/docs](https://cloud.google.com/secret-manager/docs)
  - GKE: [https://cloud.google.com/kubernetes-engine/docs](https://cloud.google.com/kubernetes-engine/docs)
  - Cloud Operations (Logging & Monitoring): [https://cloud.google.com/products/operations](https://cloud.google.com/products/operations)
- **Kubernetes Documentation**: [https://kubernetes.io/docs/](https://kubernetes.io/docs/)
- **Helm Documentation**: [https://helm.sh/docs/](https://helm.sh/docs/)
- **Terraform GCP Provider**: [https://registry.terraform.io/providers/hashicorp/google/latest/docs](https://registry.terraform.io/providers/hashicorp/google/latest/docs)

---

## 3. Interaction & Execution Workflow Protocol

To maximize productivity and minimize unnecessary confirmation friction:

1. **Planning Phase**:
   - For complex operations (infrastructure changes, multi-step pipeline builds, deployments), create a comprehensive **Implementation Plan** describing:
     - Objectives & architectural components affected.
     - Files to create or modify.
     - Execution sequence (commands, scripts, terraform actions).
     - Automated verification strategy (tests, health checks, log verification).
   - Present the plan clearly and request user approval.

2. **Autonomous Execution & Testing Phase**:
   - Once the user approves the plan, execute the step-by-step commands **autonomously without asking for confirmation before every individual terminal command**.
   - Inspect command logs, handle minor syntax or environment errors autonomously, and re-test until verified.
   - Run end-to-end post-deployment verification (e.g. `kubectl get pods`, HTTP probe checks, Cloud Deploy rollout status).

3. **Synthesis & Reporting**:
   - Present a concise walkthrough summary of completed actions, verification proof, and links/paths to modified files.

---

## 4. Standard Project Directory Structure

Maintain the following project architecture:

```text
.
├── AGENTS.md
├── terraform/
│   ├── main.tf                 # GCP Provider & module orchestration
│   ├── variables.tf            # Input variable definitions
│   ├── outputs.tf              # Infrastructure output attributes
│   ├── terraform.tfvars.example# Example variable values
│   ├── modules/
│   │   ├── gke/                # GKE cluster module
│   │   ├── artifact_registry/  # Artifact Registry repositories
│   │   ├── binary_authorization/# BinAuthz policy & attestor setup
│   │   ├── cloud_deploy/       # Delivery pipeline & targets
│   │   └── secret_manager/     # Secret definitions & IAM bindings
├── app/
│   ├── src/                    # Hello World app source (Node.js/Go/Python/HTML)
│   └── Dockerfile              # Multi-stage security-hardened build
├── helm/
│   └── hello-world/            # Helm chart
│       ├── Chart.yaml
│       ├── values.yaml
│       └── templates/
│           ├── deployment.yaml
│           ├── service.yaml
│           ├── ingress.yaml
│           ├── hpa.yaml
│           └── serviceaccount.yaml
├── pipelines/
│   ├── cloudbuild.yaml         # CI build, scan, attest & render pipeline
│   ├── clouddeploy.yaml        # CD targets and pipeline definition
│   └── binauthz-policy.yaml    # Binary Authorization policy spec
└── scripts/
    ├── verify-deployment.sh    # Post-deployment validation script
    └── setup-prerequisites.sh  # Service enablement and IAM setup script
```

---

## 5. Technical Requirements & Standards

### 5.1 GKE Infrastructure (Terraform)
- **Workload Identity**: Enable Workload Identity for all GKE clusters; do not rely on node default service account credentials.
- **Network Security**: Use Private Cluster configurations with Authorized Networks enabled.
- **Node Security**: Enable Shielded GKE Nodes and Auto-Repair/Auto-Upgrade.
- **Least Privilege IAM**: Dedicated Google Service Accounts (GSAs) for GKE Nodes, Cloud Build, and Cloud Deploy with minimal required roles.

### 5.2 Application & Container Image Security
- **Multi-Stage Dockerfiles**: Build lightweight, distroless or alpine-based runtime images.
- **Non-Root User**: Always run container processes as an unprivileged UID/GID (e.g., `10001`).
- **Tagging**: Tag images with the git commit SHA (`${SHORT_SHA}`) and avoid dynamic tags like `latest` in production manifests.

### 5.3 Helm Chart Best Practices
- Explicit `resources.requests` and `resources.limits` for CPU and Memory.
- Configure `readinessProbe` and `livenessProbe` pointing to app health endpoints.
- Support `securityContext` override (`readOnlyRootFilesystem`, `allowPrivilegeEscalation: false`).
- Parameterized replica count with Horizontal Pod Autoscaler (HPA) option.

### 5.4 GCP DevSecOps Integration
- **Cloud Build**:
  - Run container build and push image to Artifact Registry.
  - Wait for Artifact Analysis vulnerability scanning result; fail build on CRITICAL/HIGH vulnerabilities.
  - Sign/attest image using KMS key and BinAuthz attestor.
  - Render Helm templates into static K8s manifests for Cloud Deploy consumption.
- **Binary Authorization**:
  - Enforce `require_attestations` for the deployment cluster path.
  - Include emergency bypass / break-glass rules logging to Cloud Audit Logs.
- **Cloud Deploy**:
  - Define delivery targets (e.g., `dev-gke`, `prod-gke`).
  - Configure automated promotion rules and manual gate approvals where needed.
- **Secret Manager**:
  - Store application secrets in Secret Manager.
  - Mount or inject secrets into GKE pods using K8s External Secrets or Secret Store CSI Driver.
- **Cloud Logging & Monitoring**:
  - Structured JSON logging from application stdout/stderr.
  - Configure Log Sinks for Cloud Audit & Deployment logs.
  - Define alerting policies for container crashes, high CPU/RAM usage, and failed rollouts.

### 5.5 Bash Script Verification & Execution Protocol
- **Pre-Execution Check & Summary**: Before executing main commands, Bash scripts must verify and inspect what will be installed, updated, or configured. The script must display a clear summary of all planned changes and proceed only after this pre-verification.
- **Post-Execution Functional Verification**: After executing the main commands, the script must verify whether what was executed is functioning properly.
- **Clear Diagnostics on Failure**: If post-execution verification fails or errors occur, the script must output and highlight the exact error clearly.

---

## 6. Execution Quality Checklist

Before completing any task, ensure:
- [ ] Code formatted correctly (`terraform fmt`, `helm lint`, YAML validation).
- [ ] No hardcoded secrets or GCP project IDs in source code.
- [ ] Bash scripts implement pre-execution verification/preview, post-execution functional validation, and explicit error reporting.
- [ ] Official documentation consulted for any new flags or resource configurations.
- [ ] Verification steps executed and results logged.
