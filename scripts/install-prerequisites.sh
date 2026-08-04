#!/usr/bin/env bash
# ==============================================================================
# Script: install-prerequisites.sh
# Purpose: Pre-execution check, installation/update, and post-execution functional
#          verification of all Kubernetes ecosystem and CLI tools required for
#          this project.
# Packages: gcloud, gke-gcloud-auth-plugin, kubectl, k9s, helm, kubectx, kubens,
#           stern, kail, popeye, kubectl-debug, kubectl-tree, kubectl-neat,
#           jq, yq, fzf, ripgrep (rg), bat, terraform, docker, git
# ==============================================================================

set -euo pipefail

# --- Color Definitions ---
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

SUDO=""
if [ "$(id -u)" -ne 0 ]; then
  if command -v sudo &>/dev/null; then
    SUDO="sudo"
  else
    log_error "This script requires root privileges or 'sudo' to install packages."
    exit 1
  fi
fi

# Detect package manager
HAS_APT=false
if command -v apt-get &>/dev/null; then
  HAS_APT=true
fi

# Architecture detection
ARCH=$(uname -m)
case "$ARCH" in
  x86_64)        ARCH_AMD64="amd64" ;;
  aarch64|arm64) ARCH_AMD64="arm64" ;;
  *)             ARCH_AMD64="amd64" ;;
esac

echo "======================================================================"
echo -e "${CYAN} GKE DevSecOps Stack - Prerequisites Installation & Update Script${NC}"
echo "======================================================================"
echo ""

# Helper function to query component version
get_version() {
  local cmd="$1"
  case "$cmd" in
    gcloud)
      if command -v gcloud &>/dev/null; then
        gcloud version 2>/dev/null | head -n1 | awk '{print $4}' || echo "Installed"
      else echo "Not Installed"; fi
      ;;
    gke-gcloud-auth-plugin)
      if command -v gke-gcloud-auth-plugin &>/dev/null; then
        gke-gcloud-auth-plugin --version 2>/dev/null | head -n1 | awk '{print $4}' || echo "Installed"
      else echo "Not Installed"; fi
      ;;
    kubectl)
      if command -v kubectl &>/dev/null; then
        kubectl version --client --output=yaml 2>/dev/null | grep gitVersion | awk '{print $2}' || echo "Installed"
      else echo "Not Installed"; fi
      ;;
    k9s)
      if command -v k9s &>/dev/null; then
        k9s version -s 2>/dev/null | grep -i version | head -n1 | awk '{print $2}' || echo "Installed"
      else echo "Not Installed"; fi
      ;;
    helm)
      if command -v helm &>/dev/null; then
        helm version --template='{{.Version}}' 2>/dev/null || echo "Installed"
      else echo "Not Installed"; fi
      ;;
    kubectx)
      if command -v kubectx &>/dev/null; then echo "Installed"; else echo "Not Installed"; fi
      ;;
    kubens)
      if command -v kubens &>/dev/null; then echo "Installed"; else echo "Not Installed"; fi
      ;;
    stern)
      if command -v stern &>/dev/null; then
        (stern --version 2>/dev/null || stern -v 2>/dev/null) | head -n1 | awk '{print $3}' || echo "Installed"
      else echo "Not Installed"; fi
      ;;
    kail)
      if command -v kail &>/dev/null; then
        (kail version 2>/dev/null || kail --version 2>/dev/null) | head -n1 | awk '{print $2}' || echo "Installed"
      else echo "Not Installed"; fi
      ;;
    popeye)
      if command -v popeye &>/dev/null; then
        popeye version 2>/dev/null | grep -i version | head -n1 | awk '{print $2}' || echo "Installed"
      else echo "Not Installed"; fi
      ;;
    kubectl-debug)
      if command -v kubectl-debug &>/dev/null; then
        kubectl-debug --version 2>/dev/null | head -n1 | awk '{print $3}' || echo "Installed"
      else echo "Not Installed"; fi
      ;;
    kubectl-tree)
      if command -v kubectl-tree &>/dev/null; then
        kubectl-tree --version 2>/dev/null | head -n1 | awk '{print $3}' || echo "Installed"
      else echo "Not Installed"; fi
      ;;
    kubectl-neat)
      if command -v kubectl-neat &>/dev/null; then
        kubectl-neat version 2>/dev/null | head -n1 | awk '{print $3}' || echo "Installed"
      else echo "Not Installed"; fi
      ;;
    jq)
      if command -v jq &>/dev/null; then
        jq --version 2>/dev/null || echo "Installed"
      else echo "Not Installed"; fi
      ;;
    yq)
      if command -v yq &>/dev/null; then
        yq --version 2>/dev/null | awk '{print $4}' || echo "Installed"
      else echo "Not Installed"; fi
      ;;
    fzf)
      if command -v fzf &>/dev/null; then
        fzf --version 2>/dev/null | awk '{print $1}' || echo "Installed"
      else echo "Not Installed"; fi
      ;;
    ripgrep)
      if command -v rg &>/dev/null; then
        rg --version 2>/dev/null | head -n1 | awk '{print $2}' || echo "Installed"
      else echo "Not Installed"; fi
      ;;
    bat)
      if command -v bat &>/dev/null || command -v batcat &>/dev/null; then
        (bat --version 2>/dev/null || batcat --version 2>/dev/null) | awk '{print $2}' || echo "Installed"
      else echo "Not Installed"; fi
      ;;
    terraform)
      if command -v terraform &>/dev/null; then
        terraform version 2>/dev/null | head -n1 | awk '{print $2}' || echo "Installed"
      else echo "Not Installed"; fi
      ;;
    docker)
      if command -v docker &>/dev/null; then
        docker --version 2>/dev/null | awk '{print $3}' | tr -d ',' || echo "Installed"
      else echo "Not Installed"; fi
      ;;
    git)
      if command -v git &>/dev/null; then
        git --version 2>/dev/null | awk '{print $3}' || echo "Installed"
      else echo "Not Installed"; fi
      ;;
    *)
      echo "Unknown"
      ;;
  esac
}

# ==============================================================================
# STEP 1: PRE-EXECUTION CHECK & SUMMARY
# ==============================================================================
log_info "Phase 1: Pre-Execution Inspection & Verification"
echo "----------------------------------------------------------------------"

V_GCLOUD=$(get_version gcloud)
V_AUTH_PLUGIN=$(get_version gke-gcloud-auth-plugin)
V_KUBECTL=$(get_version kubectl)
V_K9S=$(get_version k9s)
V_HELM=$(get_version helm)
V_KUBECTX=$(get_version kubectx)
V_KUBENS=$(get_version kubens)
V_STERN=$(get_version stern)
V_KAIL=$(get_version kail)
V_POPEYE=$(get_version popeye)
V_K_DEBUG=$(get_version kubectl-debug)
V_K_TREE=$(get_version kubectl-tree)
V_K_NEAT=$(get_version kubectl-neat)
V_JQ=$(get_version jq)
V_YQ=$(get_version yq)
V_FZF=$(get_version fzf)
V_RIPGREP=$(get_version ripgrep)
V_BAT=$(get_version bat)
V_TERRAFORM=$(get_version terraform)
V_DOCKER=$(get_version docker)
V_GIT=$(get_version git)

printf "%-25s | %-20s | %-15s\n" "Component" "Current Status" "Planned Action"
echo "----------------------------------------------------------------------"
printf "%-25s | %-20s | %-15s\n" "gcloud (GCP SDK)" "$V_GCLOUD" "$([ "$V_GCLOUD" = "Not Installed" ] && echo "Install" || echo "Ensure/Update")"
printf "%-25s | %-20s | %-15s\n" "gke-gcloud-auth-plugin" "$V_AUTH_PLUGIN" "$([ "$V_AUTH_PLUGIN" = "Not Installed" ] && echo "Install" || echo "Ensure/Update")"
printf "%-25s | %-20s | %-15s\n" "kubectl" "$V_KUBECTL" "$([ "$V_KUBECTL" = "Not Installed" ] && echo "Install" || echo "Ensure/Update")"
printf "%-25s | %-20s | %-15s\n" "k9s" "$V_K9S" "$([ "$V_K9S" = "Not Installed" ] && echo "Install" || echo "Ensure/Update")"
printf "%-25s | %-20s | %-15s\n" "helm" "$V_HELM" "$([ "$V_HELM" = "Not Installed" ] && echo "Install" || echo "Ensure/Update")"
printf "%-25s | %-20s | %-15s\n" "kubectx" "$V_KUBECTX" "$([ "$V_KUBECTX" = "Not Installed" ] && echo "Install" || echo "Ensure/Update")"
printf "%-25s | %-20s | %-15s\n" "kubens" "$V_KUBENS" "$([ "$V_KUBENS" = "Not Installed" ] && echo "Install" || echo "Ensure/Update")"
printf "%-25s | %-20s | %-15s\n" "stern" "$V_STERN" "$([ "$V_STERN" = "Not Installed" ] && echo "Install" || echo "Ensure/Update")"
printf "%-25s | %-20s | %-15s\n" "kail" "$V_KAIL" "$([ "$V_KAIL" = "Not Installed" ] && echo "Install" || echo "Ensure/Update")"
printf "%-25s | %-20s | %-15s\n" "popeye" "$V_POPEYE" "$([ "$V_POPEYE" = "Not Installed" ] && echo "Install" || echo "Ensure/Update")"
printf "%-25s | %-20s | %-15s\n" "kubectl-debug" "$V_K_DEBUG" "$([ "$V_K_DEBUG" = "Not Installed" ] && echo "Install" || echo "Ensure/Update")"
printf "%-25s | %-20s | %-15s\n" "kubectl-tree" "$V_K_TREE" "$([ "$V_K_TREE" = "Not Installed" ] && echo "Install" || echo "Ensure/Update")"
printf "%-25s | %-20s | %-15s\n" "kubectl-neat" "$V_K_NEAT" "$([ "$V_K_NEAT" = "Not Installed" ] && echo "Install" || echo "Ensure/Update")"
printf "%-25s | %-20s | %-15s\n" "jq" "$V_JQ" "$([ "$V_JQ" = "Not Installed" ] && echo "Install" || echo "Ensure/Update")"
printf "%-25s | %-20s | %-15s\n" "yq" "$V_YQ" "$([ "$V_YQ" = "Not Installed" ] && echo "Install" || echo "Ensure/Update")"
printf "%-25s | %-20s | %-15s\n" "fzf" "$V_FZF" "$([ "$V_FZF" = "Not Installed" ] && echo "Install" || echo "Ensure/Update")"
printf "%-25s | %-20s | %-15s\n" "ripgrep (rg)" "$V_RIPGREP" "$([ "$V_RIPGREP" = "Not Installed" ] && echo "Install" || echo "Ensure/Update")"
printf "%-25s | %-20s | %-15s\n" "bat" "$V_BAT" "$([ "$V_BAT" = "Not Installed" ] && echo "Install" || echo "Ensure/Update")"
printf "%-25s | %-20s | %-15s\n" "terraform" "$V_TERRAFORM" "$([ "$V_TERRAFORM" = "Not Installed" ] && echo "Install" || echo "Ensure/Update")"
printf "%-25s | %-20s | %-15s\n" "docker" "$V_DOCKER" "$([ "$V_DOCKER" = "Not Installed" ] && echo "Install" || echo "Ensure/Update")"
printf "%-25s | %-20s | %-15s\n" "git" "$V_GIT" "$([ "$V_GIT" = "Not Installed" ] && echo "Install" || echo "Ensure/Update")"
echo "----------------------------------------------------------------------"
echo ""

log_info "Proceeding with component setup in 3 seconds..."
sleep 3

# ==============================================================================
# STEP 2: INSTALLATION & UPDATES
# ==============================================================================
echo ""
log_info "Phase 2: Executing Package Installations & Updates"
echo "----------------------------------------------------------------------"

TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

# Helper for GitHub asset download with User-Agent header and proper JSON extraction
download_github_asset() {
  local repo="$1"
  local pattern="$2"
  local dest_file="$3"
  
  local download_url
  download_url=$(curl -sL -H "User-Agent: curl" "https://api.github.com/repos/${repo}/releases/latest" | \
    grep "browser_download_url" | \
    cut -d '"' -f 4 | \
    grep -iE "$pattern" | \
    grep -v "\.sbom\.json" | \
    grep -v "\.sha256" | \
    grep -v "\.txt" | \
    head -n1 || true)
  
  if [ -n "$download_url" ]; then
    log_info "Downloading ${repo} asset from ${download_url}..."
    curl -fsSL "$download_url" -o "$dest_file"
  else
    log_warn "Could not resolve GitHub release URL for ${repo} matching pattern '${pattern}'."
    return 1
  fi
}

# 2.1 Essential Apt Packages
log_info "Installing/updating base system packages (jq, fzf, ripgrep, bat, etc.)..."
if [ "$HAS_APT" = true ]; then
  $SUDO apt-get update -y
  $SUDO apt-get install -y curl wget gnupg apt-transport-https ca-certificates lsb-release jq fzf ripgrep bat git unzip software-properties-common
  
  # Ensure bat command exists as /usr/local/bin/bat if installed as batcat
  if command -v batcat &>/dev/null && ! command -v bat &>/dev/null; then
    $SUDO ln -sf "$(command -v batcat)" /usr/local/bin/bat
  fi
fi

# 2.2 Google Cloud SDK & gke-gcloud-auth-plugin
log_info "Setting up Google Cloud SDK & gke-gcloud-auth-plugin..."
if [ "$HAS_APT" = true ]; then
  if [ ! -f /etc/apt/trusted.gpg.d/google-cloud-sdk.gpg ] && [ ! -f /usr/share/keyrings/cloud.google.gpg ]; then
    curl -fsSL https://packages.cloud.google.com/apt/doc/apt-key.gpg | $SUDO gpg --dearmor -o /usr/share/keyrings/cloud.google.gpg --yes || true
    echo "deb [signed-by=/usr/share/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" | $SUDO tee /etc/apt/sources.list.d/google-cloud-sdk.list > /dev/null
    $SUDO apt-get update -y
  fi
  $SUDO apt-get install -y google-cloud-cli google-cloud-cli-gke-gcloud-auth-plugin || true
fi

if command -v gcloud &>/dev/null; then
  if ! command -v gke-gcloud-auth-plugin &>/dev/null; then
    log_info "Installing gke-gcloud-auth-plugin via gcloud components..."
    gcloud components install gke-gcloud-auth-plugin --quiet || true
  fi
fi

# 2.3 kubectl
log_info "Setting up kubectl..."
if [ "$HAS_APT" = true ]; then
  $SUDO apt-get install -y kubectl || true
fi
if ! command -v kubectl &>/dev/null; then
  if command -v gcloud &>/dev/null; then
    gcloud components install kubectl --quiet || true
  fi
fi
if ! command -v kubectl &>/dev/null; then
  KUBECTL_VERSION=$(curl -L -s https://dl.k8s.io/release/stable.txt || echo "v1.28.2")
  curl -LO "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/${ARCH_AMD64}/kubectl"
  chmod +x kubectl
  $SUDO mv kubectl /usr/local/bin/
fi

# 2.4 Helm 3
log_info "Setting up Helm 3..."
if ! command -v helm &>/dev/null; then
  curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
fi

# 2.5 yq
log_info "Setting up yq..."
if ! command -v yq &>/dev/null; then
  if download_github_asset "mikefarah/yq" "yq_linux_${ARCH_AMD64}$" "$TMP_DIR/yq"; then
    chmod +x "$TMP_DIR/yq"
    $SUDO mv "$TMP_DIR/yq" /usr/local/bin/yq
  fi
fi

# 2.6 k9s
log_info "Setting up k9s..."
if ! command -v k9s &>/dev/null; then
  if download_github_asset "derailed/k9s" "k9s_linux_${ARCH_AMD64}\.tar\.gz$" "$TMP_DIR/k9s.tar.gz"; then
    tar -xzf "$TMP_DIR/k9s.tar.gz" -C "$TMP_DIR" k9s
    chmod +x "$TMP_DIR/k9s"
    $SUDO mv "$TMP_DIR/k9s" /usr/local/bin/k9s
  fi
fi

# 2.7 kubectx & kubens
log_info "Setting up kubectx and kubens..."
if ! command -v kubectx &>/dev/null || ! command -v kubens &>/dev/null; then
  curl -fsSL https://raw.githubusercontent.com/ahmetb/kubectx/master/kubectx -o "$TMP_DIR/kubectx"
  curl -fsSL https://raw.githubusercontent.com/ahmetb/kubectx/master/kubens -o "$TMP_DIR/kubens"
  chmod +x "$TMP_DIR/kubectx" "$TMP_DIR/kubens"
  $SUDO mv "$TMP_DIR/kubectx" "$TMP_DIR/kubens" /usr/local/bin/
fi

# 2.8 stern
log_info "Setting up stern..."
if ! command -v stern &>/dev/null; then
  if download_github_asset "stern/stern" "stern_.*_linux_${ARCH_AMD64}\.tar\.gz$" "$TMP_DIR/stern.tar.gz"; then
    tar -xzf "$TMP_DIR/stern.tar.gz" -C "$TMP_DIR" stern
    chmod +x "$TMP_DIR/stern"
    $SUDO mv "$TMP_DIR/stern" /usr/local/bin/stern
  fi
fi

# 2.9 kail
log_info "Setting up kail..."
if ! command -v kail &>/dev/null; then
  if download_github_asset "boz/kail" "kail_.*_linux_${ARCH_AMD64}\.tar\.gz$" "$TMP_DIR/kail.tar.gz"; then
    tar -xzf "$TMP_DIR/kail.tar.gz" -C "$TMP_DIR" kail
    chmod +x "$TMP_DIR/kail"
    $SUDO mv "$TMP_DIR/kail" /usr/local/bin/kail
  fi
fi

# 2.10 popeye
log_info "Setting up popeye..."
if ! command -v popeye &>/dev/null; then
  if download_github_asset "derailed/popeye" "popeye_linux_${ARCH_AMD64}\.tar\.gz$" "$TMP_DIR/popeye.tar.gz"; then
    tar -xzf "$TMP_DIR/popeye.tar.gz" -C "$TMP_DIR" popeye
    chmod +x "$TMP_DIR/popeye"
    $SUDO mv "$TMP_DIR/popeye" /usr/local/bin/popeye
  fi
fi

# 2.11 kubectl-debug
log_info "Setting up kubectl-debug..."
if ! command -v kubectl-debug &>/dev/null; then
  if download_github_asset "aylei/kubectl-debug" "kubectl-debug_.*_linux_${ARCH_AMD64}\.tar\.gz$" "$TMP_DIR/kubectl-debug.tar.gz"; then
    tar -xzf "$TMP_DIR/kubectl-debug.tar.gz" -C "$TMP_DIR" kubectl-debug
    chmod +x "$TMP_DIR/kubectl-debug"
    $SUDO mv "$TMP_DIR/kubectl-debug" /usr/local/bin/kubectl-debug
  fi
fi

# 2.12 kubectl-tree
log_info "Setting up kubectl-tree..."
if ! command -v kubectl-tree &>/dev/null; then
  if download_github_asset "ahmetb/kubectl-tree" "kubectl-tree_.*_linux_${ARCH_AMD64}\.tar\.gz$" "$TMP_DIR/kubectl-tree.tar.gz"; then
    tar -xzf "$TMP_DIR/kubectl-tree.tar.gz" -C "$TMP_DIR" kubectl-tree
    chmod +x "$TMP_DIR/kubectl-tree"
    $SUDO mv "$TMP_DIR/kubectl-tree" /usr/local/bin/kubectl-tree
  fi
fi

# 2.13 kubectl-neat
log_info "Setting up kubectl-neat..."
if ! command -v kubectl-neat &>/dev/null; then
  if download_github_asset "itaysk/kubectl-neat" "kubectl-neat_linux_${ARCH_AMD64}\.tar\.gz$" "$TMP_DIR/kubectl-neat.tar.gz"; then
    tar -xzf "$TMP_DIR/kubectl-neat.tar.gz" -C "$TMP_DIR" kubectl-neat
    chmod +x "$TMP_DIR/kubectl-neat"
    $SUDO mv "$TMP_DIR/kubectl-neat" /usr/local/bin/kubectl-neat
  fi
fi

# 2.14 HashiCorp Terraform
log_info "Setting up HashiCorp Terraform..."
if [ "$HAS_APT" = true ]; then
  if [ ! -f /usr/share/keyrings/hashicorp-archive-keyring.gpg ]; then
    wget -O- https://apt.releases.hashicorp.com/gpg | $SUDO gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg --yes || true
    echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs 2>/dev/null || echo "jammy") main" | $SUDO tee /etc/apt/sources.list.d/hashicorp.list > /dev/null
    $SUDO apt-get update -y
  fi
  $SUDO apt-get install -y terraform || true
fi

# 2.15 Docker
log_info "Setting up Docker..."
if [ "$HAS_APT" = true ] && ! command -v docker &>/dev/null; then
  $SUDO apt-get install -y docker.io || true
fi

# ==============================================================================
# STEP 3: POST-EXECUTION FUNCTIONAL VERIFICATION
# ==============================================================================
echo ""
log_info "Phase 3: Post-Execution Functional Verification"
echo "----------------------------------------------------------------------"

ERRORS=0

verify_tool() {
  local name="$1"
  local cmd="$2"
  
  echo -n "Verifying ${name}... "
  if eval "$cmd" &>/dev/null; then
    local ver
    ver=$(eval "$cmd" 2>&1 | head -n1)
    echo -e "${GREEN}[OK]${NC} ($ver)"
  else
    echo -e "${RED}[FAILED]${NC}"
    log_error "Diagnostics: Executing '$cmd' failed."
    ERRORS=$((ERRORS + 1))
  fi
}

verify_tool "Google Cloud SDK" "gcloud --version"
verify_tool "gke-gcloud-auth-plugin" "gke-gcloud-auth-plugin --version"
verify_tool "kubectl" "kubectl version --client"
verify_tool "k9s" "k9s version -s || k9s version"
verify_tool "Helm" "helm version"
verify_tool "kubectx" "kubectx --help"
verify_tool "kubens" "kubens --help"
verify_tool "stern" "stern --version"
verify_tool "kail" "kail version"
verify_tool "popeye" "popeye version"
verify_tool "kubectl-debug" "kubectl-debug --version"
verify_tool "kubectl-tree" "kubectl-tree --version"
verify_tool "kubectl-neat" "kubectl-neat version"
verify_tool "jq" "jq --version"
verify_tool "yq" "yq --version"
verify_tool "fzf" "fzf --version"
verify_tool "ripgrep" "rg --version"
verify_tool "bat" "bat --version || batcat --version"
verify_tool "Terraform" "terraform version"
verify_tool "Docker" "docker --version"
verify_tool "git" "git --version"

echo "----------------------------------------------------------------------"

if [ "$ERRORS" -eq 0 ]; then
  log_success "All prerequisites were installed/updated and functionally verified successfully!"
  exit 0
else
  log_error "Verification failed for $ERRORS component(s). Please check diagnostic output above."
  exit 1
fi
