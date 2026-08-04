# GKE Minimal DevSecOps Stack - `poc-terraform-ansible`

Este repositório contém a infraestrutura como código (IaC), manifestos de aplicação (Helm) e esteiras DevSecOps para provisionamento e implantação mínima no Google Kubernetes Engine (GKE) otimizada para o **GCP Free Tier** (custo próximo de zero).

---

## Propósito

O objetivo deste projeto é demonstrar a arquitetura completa de publicação de uma aplicação *Hello World* em Kubernetes no GCP utilizando o stack nativo de segurança e observabilidade:
1. **Infraestrutura como Código (IaC)** via Terraform para provisionamento do cluster GKE Autopilot (`gke-devsecops-cluster`), controle de políticas e permissões IAM.
2. **Empacotamento e Implantação** via Helm Chart parametrizado.
3. **Automação DevSecOps completa** (compilação, análise de vulnerabilidades, assinatura/atestação, liberação controlada e observabilidade pós-deploy).
4. **Minimização de Custos** alavancando os créditos e limites gratuitos do GCP (Free Tier).

---

## Recursos

### Fluxo de Implantação

```mermaid
flowchart TD
    A["Developer Commit / Submit"] --> B["Cloud Build (CI Pipeline)"]
    B --> C["Artifact Registry (Docker Image)"]
    C --> D["Artifact Analysis (CVE Vulnerability Scan)"]
    D --> E["Binary Authorization (Validation & Policy Check)"]
    B --> F["Cloud Deploy (CD Pipeline)"]
    F --> G["GKE Cluster (gke-devsecops-cluster in us-central1)"]
    G --> H["Pod Hello World (Node.js Alpine)"]
    H --> I["Secret Manager (Workload Identity)"]
    H --> J["Cloud Logging (Container Logs)"]
    H --> K["Cloud Monitoring (Metrics & Health)"]
```

### Recursos GCP Utilizados

- **Google Kubernetes Engine (GKE Autopilot)**: Cluster Kubernetes gerenciado em modo **Nó Privado** (`enable_private_nodes = true`) para alta segurança e compliance.
- **Artifact Registry**: Repositório de imagens Docker privadas (`hello-world-repo`).
- **Artifact Analysis**: Scan automático de vulnerabilidades em imagens salvas.
- **Binary Authorization**: Validação de conformidade das imagens autorizadas a rodar no GKE.
- **Cloud Build**: Esteira de Integração Contínua (CI) com gatilho automatizado (`hello-world-trigger`) configurado para acionar a cada `git push` no repositório (branches `main`/`master`) ao modificar arquivos em `app/**`, `helm/**`, `pipelines/**` ou `skaffold.yaml`, além de suporte a disparos manuais.
- **Cloud Deploy**: Esteira de Entrega Contínua (CD) com liberação progressiva (`hello-world-pipeline`).
- **Secret Manager**: Gestão de segredos e credenciais seguras (`app-hello-world-secret`).
- **Cloud Logging & Cloud Monitoring**: Ingestão de logs, monitoramento de saúde do cluster e aplicação.
- **Organization Policy Override**: Sobrescrita automatizada via Terraform da restrição `constraints/compute.vmExternalIpAccess`.
- **Least-Privilege IAM Bindings**: Concessão automatizada dos papéis IAM necessários (`artifactregistry.writer`, `logging.logWriter`, `clouddeploy.releaser`, `container.developer`, `storage.objectViewer`) para a Service Account de execução.

---

## Pré-requisitos

Para instalar ou atualizar automaticamente todos os componentes e dependências necessárias do ecossistema Kubernetes e GCP (incluindo `gcloud`, `gke-gcloud-auth-plugin`, `kubectl`, `k9s`, `helm`, `kubectx`, `kubens`, `stern`, `kail`, `popeye`, `kubectl-debug`, `kubectl-tree`, `kubectl-neat`, `jq`, `yq`, `fzf`, `ripgrep`, `bat`, `terraform` e `docker`), execute o script automatizado:

```bash
bash scripts/install-prerequisites.sh
```

> [!NOTE]
> Para consultar a descrição detalhada e exemplos práticos de uso de cada uma dessas ferramentas, consulte a documentação dedicada em [K8S-TOOLS.md](file:///wsl.localhost/Ubuntu-24.04/home/devopsvanilla/_prj/devopsvanilla/gke-deploy/K8S-TOOLS.md).
> Para um guia de como realizar toda a configuração de infraestrutura, conexão do repositório no Cloud Build (2ª Geração) e esteiras do Cloud Deploy **exclusivamente via `gcloud` CLI** sem utilizar Terraform, consulte [deploy-manual-cli.md](file:///wsl.localhost/Ubuntu-24.04/home/devopsvanilla/_prj/devopsvanilla/gke-deploy/deploy-manual-cli.md).
> Para o passo a passo completo de realização dessa mesma configuração utilizando **exclusivamente o Console do GCP (Interface Web)**, consulte [deploy-manual-console.md](file:///wsl.localhost/Ubuntu-24.04/home/devopsvanilla/_prj/devopsvanilla/gke-deploy/deploy-manual-console.md).



Após a instalação, certifique-se de estar autenticado no GCP e com o projeto `poc-terraform-ansible` selecionado:
```bash
gcloud auth login
gcloud auth application-default login
gcloud config set project poc-terraform-ansible
```

### Verificação Manual dos Pacotes

Caso prefira validar manualmente os principais componentes instalados:
1. **GCP CLI (`gcloud`) e `gke-gcloud-auth-plugin`**:
   ```bash
   gcloud version
   gke-gcloud-auth-plugin --version
   ```
2. **Kubernetes Observability & CLI (`kubectl`, `k9s`, `helm`, `stern`)**:
   ```bash
   kubectl version --client
   k9s version
   helm version
   stern --version
   ```
3. **Terraform (>= 1.5.0)**:
   ```bash
   terraform version
   ```

---

## Como Implantar

### Passo 1: Configurar a Conexão do Repositório GitHub (Cloud Build v2)

Caso vá utilizar o acionamento automático por `git push` via gatilho do Cloud Build, configure a conexão única do repositório no GCP:

1. **Criar a conexão no Cloud Build**:
   ```bash
   gcloud builds connections create github github-conn --region=us-central1
   ```
2. **Autorizar no navegador**:
   Acesse a URL retornada no terminal para autorizar o acesso do Cloud Build à sua conta do GitHub.

3. **Vincular o repositório**:
   ```bash
   gcloud builds repositories create gke-deploy \
     --remote-uri=https://github.com/devopsvanilla/gke-deploy.git \
     --connection=github-conn \
     --region=us-central1
   ```

### Passo 2: Provisionar a Infraestrutura via Terraform

```bash
cd terraform
terraform init
terraform plan
terraform apply -auto-approve
```

Ao finalizar, execute o comando exibido no output para configurar o `kubectl`:
```bash
gcloud container clusters get-credentials gke-devsecops-cluster --region us-central1 --project poc-terraform-ansible
```

### Passo 3: Executar o Pipeline DevSecOps (Cloud Build)

Com o gatilho `hello-world-trigger` provisionado no Terraform, você possui duas opções para acionar a esteira de CI/CD:

* **Opção A (Automática por Commit em arquivos de app/infra)**: Atualize qualquer arquivo em `app/**`, `helm/**`, `pipelines/**` ou `skaffold.yaml` e efetue um `git commit` / `git push` no repositório. O gatilho do Cloud Build interceptará a alteração e iniciará automaticamente a compilação, análise DevSecOps e o deploy no Cloud Deploy. Alterações apenas em documentação (`*.md`) ou `terraform/` são ignoradas.
* **Opção B (Manual via CLI)**: Caso deseje acionar o pipeline imediatamente sem realizar alterações no repositório, execute na raiz do projeto:
  ```bash
  cd ..
  gcloud builds submit --config=pipelines/cloudbuild.yaml .
  ```

### Passo 4: Promover a Release no Cloud Deploy

Verifique a release criada e acompanhe o rollout no GKE:

```bash
gcloud deploy releases list --delivery-pipeline=hello-world-pipeline --region=us-central1
gcloud deploy rollouts list --delivery-pipeline=hello-world-pipeline --region=us-central1
```

### Passo 5: Validar a Implantação

Execute o script de verificação automatizada:

```bash
bash scripts/verify-deployment.sh
```


---

## Como Descomissionar

Para remover todos os recursos criados e evitar qualquer cobrança futura:

1. **Remover as Releases e Targets do Cloud Deploy**:
   ```bash
   gcloud deploy targets delete gke-target --region=us-central1 --quiet || true
   gcloud deploy delivery-pipelines delete hello-world-pipeline --region=us-central1 --quiet || true
   ```

2. **Destruir a Infraestrutura com Terraform**:
   ```bash
   cd terraform
   terraform destroy -auto-approve
   ```

3. **Limpar Repositório e Imagens no Artifact Registry** (se necessário):
   ```bash
   gcloud artifacts repositories delete hello-world-repo --location=us-central1 --quiet || true
   ```

---

## Guia de Problemas Comuns

### 1. Erro `Constraint constraints/compute.vmExternalIpAccess violated`
**Sintoma**: Falha ao criar as instâncias de nó do GKE devido à política da organização.  
**Solução**: O código Terraform em `services.tf` inclui o recurso `google_project_organization_policy.allow_external_ips` e em `gke.tf` habilita o cluster privado (`enable_private_nodes = true`).

### 2. Erro `Cannot destroy cluster because deletion_protection is set to true`
**Sintoma**: O Terraform recusa destruir ou substituir o cluster existente.  
**Solução**: Defina `deletion_protection = false` no arquivo `gke.tf` ou execute `terraform state rm google_container_cluster.primary` para desvincular o estado anterior.

### 3. Erro `403 Permission Denied` ou `storage.objects.get` / `artifactregistry.repositories.uploadArtifacts` no Cloud Build
**Sintoma**: O Cloud Build falha ao carregar o código-fonte ou fazer o push da imagem Docker.  
**Solução**: O arquivo `services.tf` atribui automaticamente os papéis `roles/storage.objectViewer`, `roles/artifactregistry.writer`, `roles/logging.logWriter`, `roles/clouddeploy.releaser` e `roles/container.developer` para a Service Account Padrão de execução.

### 4. Erro `substitution key SHORT_SHA does not respect format ^_[A-Z0-9_]+$`
**Sintoma**: O `gcloud builds submit` rejeita variáveis de substituição customizadas sem `_`.  
**Solução**: O arquivo `pipelines/cloudbuild.yaml` utiliza o padrão de substituição `_TAG: 'v1.0.0'`.

### 5. Binary Authorization bloqueando o Pod (`Blocked by Binary Authorization policy`)
**Sintoma**: Pods falham na criação com mensagem de violação de política do BinAuthz.  
**Solução**: A política padrão neste projeto foi configurada para `ALWAYS_ALLOW` para fins de demonstração. Caso queira exigir atestação de imagem, certifique-se de assinar a imagem com a chave KMS configurada no Cloud Build.

---

## Referências

A tabela a seguir lista a documentação oficial de cada serviço utilizado e os custos estimados por hora operando dentro das cotas **Free Tier**:

| Serviço GCP / Ferramenta | Links da Documentação Oficial | Custo Estimado por Hora (Free Tier) |
| :--- | :--- | :--- |
| **GKE Autopilot** | [Documentação GKE Autopilot](https://cloud.google.com/kubernetes-engine/docs/concepts/autopilot-overview) | **$0.00 / hr** (Crédito de $74.40/mês cobre 1 cluster; alocação de pod minimal = ~$0.0002/hr) |
| **Artifact Registry** | [Doc Artifact Registry](https://cloud.google.com/artifact-registry/docs) | **$0.00 / hr** (Até 0.5 GB/mês de armazenamento gratuito) |
| **Artifact Analysis** | [Doc Artifact Analysis](https://cloud.google.com/artifact-registry/docs/vulnerabilities-overview) | **$0.00 / hr** (Scans de vulnerabilidade em imagens básicas incluídos na cota) |
| **Binary Authorization** | [Doc Binary Authorization](https://cloud.google.com/binary-authorization/docs) | **$0.00 / hr** (Avaliação de política gratuita) |
| **Cloud Build** | [Doc Cloud Build](https://cloud.google.com/build/docs) | **$0.00 / hr** (Até 120 build-minutes/dia gratuitos) |
| **Cloud Deploy** | [Doc Cloud Deploy](https://cloud.google.com/deploy/docs) | **$0.00 / hr** (Sem taxa de gerenciamento para pipelines ativas) |
| **Secret Manager** | [Doc Secret Manager](https://cloud.google.com/secret-manager/docs) | **$0.00 / hr** (Primeiras 6 versões ativas de segredos são gratuitas) |
| **Cloud Logging** | [Doc Cloud Logging](https://cloud.google.com/logging/docs) | **$0.00 / hr** (Primeiros 50 GiB/mês de logs são gratuitos) |
| **Cloud Monitoring** | [Doc Cloud Monitoring](https://cloud.google.com/monitoring/docs) | **$0.00 / hr** (Primeiros 150 MiB/mês de métricas são gratuitos) |
| **Kubernetes** | [Kubernetes Documentation](https://kubernetes.io/docs/) | Open Source / Gratuito |
| **Helm** | [Helm Documentation](https://helm.sh/docs/) | Open Source / Gratuito |
| **Terraform** | [Terraform GCP Provider](https://registry.terraform.io/providers/hashicorp/google/latest/docs) | Open Source / Gratuito |
