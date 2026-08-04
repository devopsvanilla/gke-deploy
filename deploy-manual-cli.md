# Guia de Implantação e Vínculo Manual via GCP CLI (`gcloud`)

Este guia descreve o procedimento completo para criar, vincular e executar manualmente todos os componentes do fluxo DevSecOps (Cloud Build, Artifact Registry, Cloud Deploy e GKE) utilizando **exclusivamente a interface de linha de comando (`gcloud` CLI)**.

---

## 📌 Visão Geral

Este procedimento é útil quando você deseja:
1. Configurar o vínculo com o **Cloud Build (2ª Geração)** e **Cloud Deploy** sem depender do Terraform.
2. Executar a compilação, teste, criação de release e rollout manualmente via terminal.
3. Entender a fundo os comandos e permissões IAM exigidos pelo ecossistema GCP.

---

## 🛠️ 1. Variáveis de Ambiente

Abra o terminal em seu ambiente Linux/WSL e defina as variáveis base para reutilização nos comandos:

```bash
export PROJECT_ID="poc-terraform-ansible"
export REGION="us-central1"
export CLUSTER_NAME="gke-devsecops-cluster"
export REPO_NAME="hello-world-repo"
export PIPELINE_NAME="hello-world-pipeline"
export TARGET_NAME="gke-target"
export TRIGGER_NAME="hello-world-trigger"
export CONNECTION_NAME="github-conn"
export GITHUB_REPO_URI="https://github.com/devopsvanilla/gke-deploy.git"

# Garantir o projeto ativo no gcloud
gcloud config set project $PROJECT_ID
```

> [!NOTE]
> **Papel na solução**: As Variáveis de Ambiente padronizam a identificação do projeto GCP (`poc-terraform-ansible`), região e nomes de recursos para garantir a execução previsível dos comandos e evitar erros de direcionamento de ambiente.

---

## 🔌 2. Ativação das APIs do GCP

Habilite todas as APIs necessárias para o funcionamento do ecossistema Kubernetes, CI/CD, Segurança e Observabilidade:

```bash
gcloud services enable \
  container.googleapis.com \
  artifactregistry.googleapis.com \
  cloudbuild.googleapis.com \
  clouddeploy.googleapis.com \
  binaryauthorization.googleapis.com \
  secretmanager.googleapis.com \
  containerscanning.googleapis.com \
  logging.googleapis.com \
  monitoring.googleapis.com
```

> [!NOTE]
> **Papel na solução**: A Ativação das APIs habilita os serviços gerenciados da nuvem (GKE, Artifact Registry, Cloud Build, Cloud Deploy, Secret Manager, Binary Authorization, Container Scanning, Logging e Monitoring) necessários para executar o cluster e a esteira DevSecOps.

---

## 🔐 3. Configuração de Permissões IAM (Service Accounts)

Obtenha o número do projeto e conceda os papéis necessários para a Service Account do Compute Engine e do Cloud Build:

```bash
# Obter o número do projeto GCP
PROJECT_NUMBER=$(gcloud projects describe $PROJECT_ID --format="value(projectNumber)")
COMPUTE_SA="${PROJECT_NUMBER}-compute@developer.gserviceaccount.com"
CLOUDBUILD_SA="service-${PROJECT_NUMBER}@gcp-sa-cloudbuild.iam.gserviceaccount.com"

# 1. Permissões para a Service Account Padrão do Compute (CI/CD execution)
gcloud projects add-iam-policy-binding $PROJECT_ID --member="serviceAccount:${COMPUTE_SA}" --role="roles/artifactregistry.writer"
gcloud projects add-iam-policy-binding $PROJECT_ID --member="serviceAccount:${COMPUTE_SA}" --role="roles/storage.admin"
gcloud projects add-iam-policy-binding $PROJECT_ID --member="serviceAccount:${COMPUTE_SA}" --role="roles/storage.objectViewer"
gcloud projects add-iam-policy-binding $PROJECT_ID --member="serviceAccount:${COMPUTE_SA}" --role="roles/clouddeploy.releaser"
gcloud projects add-iam-policy-binding $PROJECT_ID --member="serviceAccount:${COMPUTE_SA}" --role="roles/clouddeploy.jobRunner"
gcloud projects add-iam-policy-binding $PROJECT_ID --member="serviceAccount:${COMPUTE_SA}" --role="roles/container.developer"
gcloud projects add-iam-policy-binding $PROJECT_ID --member="serviceAccount:${COMPUTE_SA}" --role="roles/logging.logWriter"
gcloud projects add-iam-policy-binding $PROJECT_ID --member="serviceAccount:${COMPUTE_SA}" --role="roles/iam.serviceAccountUser"

# 2. Permissões para a Service Account dedicada (sa-gke-pipeline)
PIPELINE_SA="sa-gke-pipeline@${PROJECT_ID}.iam.gserviceaccount.com"
gcloud projects add-iam-policy-binding $PROJECT_ID --member="serviceAccount:${PIPELINE_SA}" --role="roles/artifactregistry.writer"
gcloud projects add-iam-policy-binding $PROJECT_ID --member="serviceAccount:${PIPELINE_SA}" --role="roles/storage.admin"
gcloud projects add-iam-policy-binding $PROJECT_ID --member="serviceAccount:${PIPELINE_SA}" --role="roles/storage.objectViewer"
gcloud projects add-iam-policy-binding $PROJECT_ID --member="serviceAccount:${PIPELINE_SA}" --role="roles/clouddeploy.releaser"
gcloud projects add-iam-policy-binding $PROJECT_ID --member="serviceAccount:${PIPELINE_SA}" --role="roles/clouddeploy.jobRunner"
gcloud projects add-iam-policy-binding $PROJECT_ID --member="serviceAccount:${PIPELINE_SA}" --role="roles/container.developer"
gcloud projects add-iam-policy-binding $PROJECT_ID --member="serviceAccount:${PIPELINE_SA}" --role="roles/logging.logWriter"
gcloud projects add-iam-policy-binding $PROJECT_ID --member="serviceAccount:${PIPELINE_SA}" --role="roles/iam.serviceAccountUser"

# 3. Permissão de atuação (ActAs) entre a sa-gke-pipeline e a Service Account do Compute Engine
gcloud iam service-accounts add-iam-policy-binding ${COMPUTE_SA} \
  --member="serviceAccount:${PIPELINE_SA}" \
  --role="roles/iam.serviceAccountUser"

# 4. Permissão de Secret Manager para o agente interno do Cloud Build (Obrigatório para conexões v2)
gcloud projects add-iam-policy-binding $PROJECT_ID --member="serviceAccount:${CLOUDBUILD_SA}" --role="roles/secretmanager.admin"
```

> [!IMPORTANT]
> **Acesso a Buckets do Cloud Deploy (`storage.admin`)**:
> Ao criar releases (`gcloud deploy releases create`), o Cloud Deploy cria e lê automaticamente um bucket de staging no Cloud Storage (com sufixo `_clouddeploy`). A Service Account precisa obrigatoriamente do papel **`roles/storage.admin`** para obter a permissão `storage.buckets.get` e realizar o upload dos artefatos de deploy.

> [!NOTE]
> **Papel na solução**: A Configuração de Permissões IAM garante o princípio do menor privilégio (Least Privilege), permitindo que as Service Accounts de execução (`COMPUTE_SA` e `sa-gke-pipeline`) compilem imagens, acessem segredos no Secret Manager, publiquem logs no Cloud Logging e criem/executem os releases no Cloud Deploy de forma totalmente autorizada.

---

## 📦 4. Provisionar Artifact Registry e Secret Manager

### 4.1 Criar o Repositório no Artifact Registry
```bash
gcloud artifacts repositories create $REPO_NAME \
  --repository-format=docker \
  --location=$REGION \
  --description="Repositório Docker para a aplicação Hello World"
```

### 4.2 Criar o Segredo no Secret Manager
```bash
gcloud secrets create app-hello-world-secret --replication-policy="automatic"

# Adicionar a primeira versão do segredo
echo -n "hello-world-secret-value-v1" | gcloud secrets versions add app-hello-world-secret --data-file=-
```

> [!NOTE]
> **Papel na solução**: O Artifact Registry armazena e versiona as imagens Docker privadas produzidas no build. O Secret Manager armazena de forma criptografada credenciais e segredos da aplicação injetados no Kubernetes via Workload Identity.

---

## 🔗 5. Criar a Conexão do GitHub no Cloud Build (2ª Geração)

### 5.1 Criar a Conexão
```bash
gcloud builds connections create github $CONNECTION_NAME --region=$REGION
```

> [!IMPORTANT]
> O comando acima exibirá uma URL do Google Accounts no terminal. Copie o link, abra-o no navegador e autorize a integração do aplicativo Cloud Build com a sua conta do GitHub.

### 5.2 Vincular o Repositório GitHub à Conexão
Após autorizar no navegador, vincule o repositório do projeto:

```bash
gcloud builds repositories create gke-deploy \
  --remote-uri=$GITHUB_REPO_URI \
  --connection=$CONNECTION_NAME \
  --region=$REGION
```

> [!NOTE]
> **Papel na solução**: A Conexão de 2ª Geração estabelece o vínculo de comunicação autenticada via OAuth entre o GitHub e o GCP Cloud Build, permitindo ao GCP receber eventos e ler o repositório de forma segura.

---

## 🎯 6. Criar o Gatilho (Trigger) no Cloud Build

Crie o gatilho automatizado vinculado à conexão da 2ª Geração e filtrado para alterar somente os caminhos de aplicação e infraestrutura:

```bash
gcloud builds triggers create github \
  --name=$TRIGGER_NAME \
  --region=$REGION \
  --repository="projects/${PROJECT_ID}/locations/${REGION}/connections/${CONNECTION_NAME}/repositories/gke-deploy" \
  --branch-pattern="^(main|master)$" \
  --build-config="pipelines/cloudbuild.yaml" \
  --included-files="app/**,helm/**,pipelines/**,skaffold.yaml" \
  --service-account="projects/${PROJECT_ID}/serviceAccounts/${COMPUTE_SA}" \
  --substitution-variables="_TAG=v1.0.0"
```

> [!NOTE]
> **Papel na solução**: O Gatilho do Cloud Build automatiza a Integração Contínua (CI). Ele escuta envios de código (`git push`) nas branches principais e dispara a compilação da imagem, scan de vulnerabilidades (CVE) e a criação da release no Cloud Deploy.

---

## 🚀 7. Aplicar Pipeline e Target do Cloud Deploy

Nesta etapa, registramos a Delivery Pipeline e o Target GKE no Cloud Deploy.

### 7.1 Definir o Target (GKE Target)
Crie um arquivo temporário `target.yaml`:

```yaml
apiVersion: deploy.cloud.google.com/v1
kind: Target
metadata:
  name: gke-target
  namespace: default
description: Target do Cluster GKE Autopilot
gke:
  cluster: projects/poc-terraform-ansible/locations/us-central1/clusters/gke-devsecops-cluster
```

Aplique o target via CLI:
```bash
gcloud deploy targets apply --file=target.yaml --region=$REGION
```

### 7.2 Definir a Delivery Pipeline
Crie um arquivo temporário `pipeline.yaml`:

```yaml
apiVersion: deploy.cloud.google.com/v1
kind: DeliveryPipeline
metadata:
  name: hello-world-pipeline
description: Esteira de Entrega Contínua para Hello World
serialPipeline:
  stages:
  - targetId: gke-target
```

Aplique a pipeline via CLI:
```bash
gcloud deploy delivery-pipelines apply --file=pipeline.yaml --region=$REGION
```

> [!NOTE]
> **Papel na solução**: O Cloud Deploy orquestra a Entrega Contínua (CD). A Delivery Pipeline define o fluxo de promoção da aplicação, enquanto o Target vincula a esteira ao cluster Kubernetes (GKE) de destino.

---

## 🧪 8. Executar o Deploy Manualmente via CLI

Caso queira disparar o fluxo imediatamente via terminal sem realizar um `git push`:

### 8.1 Disparar a Compilação e Criação de Release no Cloud Build
Executado a partir da raiz do repositório:

```bash
gcloud builds submit --config=pipelines/cloudbuild.yaml .
```

### 8.2 Acompanhar o Rollout no Cloud Deploy

```bash
# Listar as releases geradas
gcloud deploy releases list --delivery-pipeline=$PIPELINE_NAME --region=$REGION

# Listar e acompanhar os rollouts
gcloud deploy rollouts list --delivery-pipeline=$PIPELINE_NAME --region=$REGION
```

> [!NOTE]
> **Papel na solução**: A Execução do Deploy compila a aplicação, empacota via Skaffold/Helm, aplica as políticas de segurança de Binary Authorization e realiza o rollout controlado dos pods no GKE.

---

## 🌐 Como fazer a implantação em multiplos ambientes

A orquestração de múltiplos ambientes (como `dev` $\rightarrow$ `staging` $\rightarrow$ `prod`) ou deploys multi-regionais no Cloud Deploy é realizada declarativamente estendendo as definições de `DeliveryPipeline` e `Target` via arquivo YAML e utilizando a CLI `gcloud` para gerenciar as promoções e aprovações.

### 1. Definição Declarativa de Múltiplos Targets e Pipeline

Para orquestrar a progressão entre ambientes com trava de segurança para Produção, crie um arquivo de manifesto multi-ambiente (ex: `pipelines/clouddeploy-multi.yaml`):

```yaml
apiVersion: deploy.cloud.google.com/v1
kind: DeliveryPipeline
metadata:
  name: hello-world-pipeline
description: Esteira multi-ambiente de Entrega Contínua para Hello World
serialPipeline:
  stages:
    - targetId: gke-dev
    - targetId: gke-staging
    - targetId: gke-prod
---
# Ambiente de Desenvolvimento
apiVersion: deploy.cloud.google.com/v1
kind: Target
metadata:
  name: gke-dev
description: Cluster GKE de Desenvolvimento
gke:
  cluster: projects/poc-terraform-ansible/locations/us-central1/clusters/gke-dev-cluster
---
# Ambiente de Staging (Homologação)
apiVersion: deploy.cloud.google.com/v1
kind: Target
metadata:
  name: gke-staging
description: Cluster GKE de Homologação
gke:
  cluster: projects/poc-terraform-ansible/locations/us-central1/clusters/gke-staging-cluster
---
# Ambiente de Produção (com aprovação manual requerida)
apiVersion: deploy.cloud.google.com/v1
kind: Target
metadata:
  name: gke-prod
description: Cluster GKE de Produção
requireApproval: true # 🔒 Trava o deploy em Produção até aprovação explicita
gke:
  cluster: projects/poc-terraform-ansible/locations/us-central1/clusters/gke-prod-cluster
```

#### Aplicar as configurações via CLI:
```bash
gcloud deploy apply --file=pipelines/clouddeploy-multi.yaml --region=$REGION
```

---

### 2. Passo a Passo de Execução e Orquestração via CLI

#### 2.1 Criar a Release Inicial
Ao disparar uma nova release (via Cloud Build ou `gcloud deploy releases create`), ela é enviada automaticamente para o primeiro estágio (`gke-dev`):

```bash
gcloud deploy releases create release-v1-0-0 \
  --delivery-pipeline=$PIPELINE_NAME \
  --region=$REGION \
  --source=. \
  --images=hello-world=us-central1-docker.pkg.dev/$PROJECT_ID/$REPO_NAME/hello-world:v1.0.0
```

#### 2.2 Promover para Staging (Homologação)
Após validar o ambiente de Desenvolvimento, promova a release para o próximo estágio (`gke-staging`):

```bash
gcloud deploy releases promote \
  --release=release-v1-0-0 \
  --delivery-pipeline=$PIPELINE_NAME \
  --region=$REGION
```

#### 2.3 Promover e Aprovar Deploy em Produção
Ao promover para Produção (`gke-prod`), como a opção `requireApproval: true` está habilitada, a release entra no estado `PENDING_APPROVAL`:

1. **Promover a release:**
   ```bash
   gcloud deploy releases promote \
     --release=release-v1-0-0 \
     --delivery-pipeline=$PIPELINE_NAME \
     --region=$REGION
   ```

2. **Identificar o Rollout pendente:**
   ```bash
   gcloud deploy rollouts list \
     --delivery-pipeline=$PIPELINE_NAME \
     --region=$REGION \
     --filter="state=PENDING_APPROVAL"
   ```

3. **Aprovar o Rollout em Produção:**
   ```bash
   gcloud deploy rollouts approve <NOME_DO_ROLLOUT> \
     --delivery-pipeline=$PIPELINE_NAME \
     --region=$REGION
   ```

#### 2.4 Executar Rollback Emergencial em Qualquer Target
Caso ocorra uma falha após a implantação, execute o rollback no ambiente desejado para retornar à última versão saudável:

```bash
gcloud deploy rollouts rollback \
  --delivery-pipeline=$PIPELINE_NAME \
  --region=$REGION \
  --target=gke-prod
```

> [!NOTE]
> **Papel na solução**: A seção de Implantação em Múltiplos Ambientes demonstra como escalar a esteira de CD via linha de comando (`gcloud`), garantindo a rastreabilidade entre os clusters de Dev, Staging e Prod, integrando travas de governança com aprovação manual antes da liberação em produção.

---

## 🔍 9. Validar a Implantação

Execute o script de verificação automatizado incluído no projeto:

```bash
bash scripts/verify-deployment.sh
```

Ou consulte manualmente o Pod e a resposta do endpoint:

```bash
# Obter credenciais do cluster
gcloud container clusters get-credentials $CLUSTER_NAME --region $REGION

# Checar Pods
kubectl get pods -l app.kubernetes.io/name=hello-world

# Testar resposta HTTP do Pod
POD_NAME=$(kubectl get pods -l app.kubernetes.io/name=hello-world -o jsonpath='{.items[0].metadata.name}')
kubectl exec -it $POD_NAME -- wget -qO- http://localhost:3000/
```

> [!NOTE]
> **Papel na solução**: A Validação confirma que a aplicação está saudável (`1/1 Running`), que os serviços de rede do Kubernetes estão ativos e que o Pod está respondendo corretamente aos testes de HTTP/health check.

---

## 🧹 10. Descomissionar Recursos via CLI

Para remover todos os recursos criados e evitar custos futuros:

```bash
# 1. Remover Gatilho e Conexão do Cloud Build
gcloud builds triggers delete $TRIGGER_NAME --region=$REGION --quiet
gcloud builds repositories delete gke-deploy --connection=$CONNECTION_NAME --region=$REGION --quiet
gcloud builds connections delete $CONNECTION_NAME --region=$REGION --quiet

# 2. Remover Cloud Deploy Pipeline e Target
gcloud deploy targets delete $TARGET_NAME --region=$REGION --quiet
gcloud deploy delivery-pipelines delete $PIPELINE_NAME --region=$REGION --quiet

# 3. Remover Repositório e Imagens do Artifact Registry
gcloud artifacts repositories delete $REPO_NAME --location=$REGION --quiet
```

> [!NOTE]
> **Papel na solução**: O Descomissionamento garante a limpeza completa dos componentes e pipelines temporários criados, evitando qualquer cobrança indesejada e mantendo a otimização de custos do GCP Free Tier.

---

## 🔑 Como Utilizar Segredos

### Boas Práticas de DevSecOps
- **Fonte Única da Verdade**: O **GCP Secret Manager** deve ser o único local de armazenamento e gerenciamento de segredos, senhas e chaves privadas.
- **Sem Segredos em Texto Claro no Git**: O arquivo `values.yaml` do Helm ou qualquer repositório de código **nunca** deve conter o valor em texto claro de segredos. O `values.yaml` deve armazenar apenas metadados e referências de nomes (ex: `name: app-hello-world-secret`).

---

### Formas de Consumo de Segredos no Kubernetes (GKE)

#### Abordagem 1: Injeção por Variável de Ambiente via Secret Store CSI Driver ou External Secrets Operator (ESO)
Se a aplicação exige receber o segredo via variável de ambiente (ex: `process.env.APP_SECRET`):
1. O controlador/driver sincroniza o segredo `app-hello-world-secret` do GCP Secret Manager para um objeto `Secret` nativo no Kubernetes.
2. O `deployment.yaml` consome a chave de forma segura usando `valueFrom.secretKeyRef`:
   ```yaml
   env:
     - name: NODE_ENV
       value: {{ .Values.env.NODE_ENV | quote }}
     - name: APP_SECRET
       valueFrom:
         secretKeyRef:
           name: app-hello-world-k8s-secret
           key: secret-payload
   ```
3. A aplicação consome a variável `process.env.APP_SECRET` normalmente sem que a senha tenha ficado gravada no Git.

#### Abordagem 2: Leitura Direta via SDK do GCP (Workload Identity)
Se a aplicação puder consultar o GCP Secret Manager diretamente via código:
1. Utiliza-se a biblioteca oficial da linguagem (ex: `@google-cloud/secret-manager` em Node.js).
2. O **Workload Identity** autentica a Kubernetes Service Account com a GCP Service Account vinculada com a role `roles/secretmanager.secretAccessor`.
3. A aplicação consulta o valor em tempo de execução, permitindo rotação de chaves sem necessidade de reiniciar o Pod.

> [!NOTE]
> **Papel na solução**: A seção Como Utilizar Segredos orienta os desenvolvedores sobre a arquitetura correta de integração entre o GCP Secret Manager, Helm e GKE, garantindo conformidade com os padrões de segurança DevSecOps sem expor dados confidenciais nos artefatos de código.

