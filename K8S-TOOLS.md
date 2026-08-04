# Ferramentas Ecossistema Kubernetes & DevOps (`K8S-TOOLS.md`)

Este documento descreve as utilidades e ferramentas de linha de comando disponibilizadas pelo script `scripts/install-prerequisites.sh` para gestão, observabilidade, depuração e manipulação de recursos Kubernetes e infraestrutura GCP.

---

## Tabela Resumo das Ferramentas

| Ferramenta | Categoria | Descrição / O que faz | Exemplo Prático de Uso |
| :--- | :--- | :--- | :--- |
| **`gcloud`** | GCP Infrastructure | CLI oficial do Google Cloud para gestão de recursos e clusters GKE. | `gcloud container clusters get-credentials gke-devsecops-cluster --region us-central1` |
| **`gke-gcloud-auth-plugin`** | GKE Security | Plugin de autenticação GCP IAM para obter tokens seguros do `kubectl`. | `kubectl get nodes` *(Autenticação transparente via IAM)* |
| **`kubectl`** | K8s CLI Base | CLI oficial do Kubernetes para gerenciar recursos do cluster. | `kubectl get pods -n default` |
| **`k9s`** | Terminal UI | Interface de terminal (TUI) interativa e em tempo real para navegação e gestão do Kubernetes. | `k9s` |
| **`helm`** | Package Manager | Gerenciador de pacotes e implantações em Kubernetes via Charts parametrizados. | `helm upgrade --install hello-world ./helm/hello-world` |
| **`kubectx`** | Cluster Context | Alterna rapidamente entre diferentes contextos/clusters do Kubernetes. | `kubectx gke_poc-terraform-ansible_us-central1_gke-devsecops-cluster` |
| **`kubens`** | Namespace Switch | Alterna instantaneamente o namespace padrão de trabalho do `kubectl`. | `kubens kube-system` |
| **`stern`** | Multi-Pod Tail Logging | Visualizador de logs tail em tempo real para múltiplos Pods e containers simultâneos com regex e suporte a cores. | `stern hello-world-.* --namespace default` |
| **`kail`** | Stream Pod Logs | Streaming contínuo de logs agrupados por serviços, deployments ou labels. | `kail --deploy hello-world` |
| **`popeye`** | Cluster Sanitizer / Audit | Auditor de saúde e boas práticas que analisa o cluster em busca de inconsistências, sobre-alocações ou falhas de configuração. | `popeye` |
| **`kubectl-debug`** | Pod Debugging | Plugin para anexar containers de diagnóstico (*ephemeral containers*) a pods em execução sem interromper o serviço. | `kubectl debug pod/hello-world-xxx -it --image=busybox` |
| **`kubectl-tree`** | Hierarchy Visualizer | Exibe a árvore de hierarquia e relacionamentos de recursos Kubernetes (OwnerReferences). | `kubectl tree deployment hello-world` |
| **`kubectl-neat`** | Manifest Cleaner | Limpa manifestos YAML exportados pelo `kubectl get`, removendo metadados redundantes (`managedFields`, status, timestamps). | `kubectl get deployment hello-world -o yaml \| kubectl neat` |
| **`jq`** | JSON Processor | Processador e formatador de dados JSON via linha de comando. | `kubectl get pods -o json \| jq '.items[].metadata.name'` |
| **`yq`** | YAML Processor | Processador e formatador leve de arquivos YAML via linha de comando (sintaxe idêntica ao jq). | `yq '.spec.template.spec.containers[0].image' helm/hello-world/values.yaml` |
| **`fzf`** | Fuzzy Finder | Buscador interativo fuzzy em linha de comando para autocompletar e selecionar recursos em tempo real. | `kubectl get pods -o name \| fzf` |
| **`ripgrep` (`rg`)** | Fast File Search | Utilitário ultra-rápido de busca por expressões regulares e padrões de texto em código e manifestos. | `rg "imagePullPolicy" helm/` |
| **`bat`** | Enhanced Cat / Viewer | Substituto do `cat` com sintaxe colorida, números de linhas e integração com git. | `bat helm/hello-world/values.yaml` |

---

## Exemplos Práticos de Utilização

### 1. Navegação Interativa e Gestão de Contexto
- **Trocar de Namespace rapidamente**:
  ```bash
  kubens kube-system
  ```
- **Alternar de Contexto/Cluster**:
  ```bash
  kubectx
  ```
- **Abrir Dashboard Interativo no Terminal**:
  ```bash
  k9s
  ```

### 2. Observabilidade e Ingestão de Logs
- **Acompanhar logs de múltiplos pods por regex**:
  ```bash
  stern "hello-world-.*" --since 5m
  ```
- **Filtro de logs de todos os pods de um Deployment**:
  ```bash
  kail --deploy hello-world
  ```

### 3. Diagnóstico e Auditoria do Cluster
- **Análise completa de segurança e boas práticas do cluster**:
  ```bash
  popeye
  ```
- **Visualizar a árvore de dependências de um Deployment (Pods, ReplicaSets, HPA)**:
  ```bash
  kubectl tree deployment hello-world
  ```
- **Exportar um manifesto limpo (sem metadados do servidor)**:
  ```bash
  kubectl get deployment hello-world -o yaml | kubectl neat > clean-deployment.yaml
  ```

### 4. Manipulação de Arquivos e Filtros (DevOps Tooling)
- **Extrair nomes e status de todos os pods usando `jq`**:
  ```bash
  kubectl get pods -o json | jq -r '.items[] | "\(.metadata.name) \(.status.phase)"'
  ```
- **Buscar termos em manifestos usando `ripgrep`**:
  ```bash
  rg "resources" helm/
  ```
- **Visualizar arquivo com destaque de sintaxe (`bat`)**:
  ```bash
  bat pipelines/cloudbuild.yaml
  ```
