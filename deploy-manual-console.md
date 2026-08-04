# Guia de Implantação e Vínculo Manual via Console do GCP (Interface Web)

Este guia descreve o procedimento passo a passo para configurar, vincular e executar manualmente todos os componentes do fluxo DevSecOps (Cloud Build, Artifact Registry, Cloud Deploy e GKE) utilizando **exclusivamente a interface gráfica do Console do GCP**.

---

## 📌 Visão Geral

Este procedimento é ideal para quem prefere realizar o provisionamento visualmente pelo navegador, compreendendo os menus, telas de configuração de permissões IAM, conexões do GitHub e esteiras de entrega contínua do Google Cloud Platform.

---

## 🧭 1. Seleção do Projeto e Ativação de APIs

### 1.1 Selecionar o Projeto
1. Acesse o [Console do GCP](https://console.cloud.google.com/).
2. No menu superior esquerdo (seletor de projetos), certifique-se de selecionar o projeto **`poc-terraform-ansible`**.

### 1.2 Habilitar as APIs Necessárias
1. No menu de navegação lateral (três barras ☰), vá em **APIs e Serviços** > **Biblioteca**.
2. Pesquise e ative cada uma das seguintes APIs (clicando no card e depois no botão **Ativar**):
   - **Kubernetes Engine API** (`container.googleapis.com`)
   - **Artifact Registry API** (`artifactregistry.googleapis.com`)
   - **Cloud Build API** (`cloudbuild.googleapis.com`)
   - **Cloud Deploy API** (`clouddeploy.googleapis.com`)
   - **Binary Authorization API** (`binaryauthorization.googleapis.com`)
   - **Secret Manager API** (`secretmanager.googleapis.com`)
   - **Container Scanning API** (`containerscanning.googleapis.com`)
   - **Cloud Logging API** (`logging.googleapis.com`)
   - **Cloud Monitoring API** (`monitoring.googleapis.com`)

> [!NOTE]
> **Papel na solução**: A Ativação de APIs libera no painel do GCP os serviços gerenciados (GKE, Artifact Registry, Cloud Build, Cloud Deploy, Secret Manager, Binary Authorization, Container Scanning, Logging e Monitoring) essenciais para operar o cluster e o pipeline DevSecOps.

---

## 🔐 2. Configuração de Permissões IAM (IAM & Admin)

### 2.1 Permissões para a Service Account Padrão do Compute Engine
1. No menu lateral, acesse **IAM e Administração** > **IAM**.
2. Localize a Service Account Padrão do Compute Engine (formato `<PROJECT_NUMBER>-compute@developer.gserviceaccount.com`).
3. Clique no ícone de lápis ✏️ (**Editar participante**) ao lado da Service Account.
4. Clique em **+ Adicionar outro papel** e atribua os seguintes papéis (roles):
   - **Escritor do Artifact Registry** (`roles/artifactregistry.writer`)
   - **Administrador do Storage** (`roles/storage.admin`)
   - **Visualizador de objetos do Storage** (`roles/storage.objectViewer`)
   - **Liberador do Cloud Deploy** (`roles/clouddeploy.releaser`)
   - **Executor de jobs do Cloud Deploy** (`roles/clouddeploy.jobRunner`)
   - **Desenvolvedor do Kubernetes Engine** (`roles/container.developer`)
   - **Gravação de logs** (`roles/logging.logWriter`)
   - **Usuário da conta de serviço** (`roles/iam.serviceAccountUser`)
5. Clique em **Salvar**.

### 2.2 Permissões para a Service Account Dedicada (`sa-gke-pipeline`)
Se você utilizar a Service Account personalizada `sa-gke-pipeline@poc-terraform-ansible.iam.gserviceaccount.com` (criada pelo Terraform ou manualmente):
1. Na mesma tela de **IAM**, se a conta ainda não existir na lista principal, clique em **+ Conceder Acesso** no topo da página.
2. Em **Novos participantes**, digite o e-mail: `sa-gke-pipeline@<PROJECT_ID>.iam.gserviceaccount.com`.
3. Atribua os papéis:
   - **Liberador do Cloud Deploy** (`roles/clouddeploy.releaser`)
   - **Executor de jobs do Cloud Deploy** (`roles/clouddeploy.jobRunner`)
   - **Escritor do Artifact Registry** (`roles/artifactregistry.writer`)
   - **Administrador do Storage** (`roles/storage.admin`)
   - **Visualizador de objetos do Storage** (`roles/storage.objectViewer`)
   - **Desenvolvedor do Kubernetes Engine** (`roles/container.developer`)
   - **Gravação de logs** (`roles/logging.logWriter`)
   - **Usuário da conta de serviço** (`roles/iam.serviceAccountUser`)
4. Clique em **Salvar**.

### 2.3 Vincular Permissão de Atuação (ActAs) na Conta do Compute Engine
1. No menu lateral, acesse **IAM e Administração** > **Contas de Serviço**.
2. Clique no nome da Service Account do Compute Engine (`<PROJECT_NUMBER>-compute@developer.gserviceaccount.com`).
3. Acesse a aba **Permissões** no menu superior da conta de serviço.
4. Clique no botão **+ Conceder Acesso**.
5. Em **Novos participantes**, insira: `sa-gke-pipeline@<PROJECT_ID>.iam.gserviceaccount.com`.
6. Selecione o papel **Usuário da conta de serviço** (`roles/iam.serviceAccountUser`).
7. Clique em **Salvar**.

### 2.4 Permissão para o Agente do Cloud Build (Secret Manager)
1. De volta à tela de **IAM**, marque a opção **Incluir concessões de papel fornecidas pelo Google** no canto superior direito.
2. Localize a conta do agente Cloud Build (formato `service-<PROJECT_NUMBER>@gcp-sa-cloudbuild.iam.gserviceaccount.com`).
3. Clique no lápis ✏️ e adicione o papel:
   - **Administrador do Secret Manager** (`roles/secretmanager.admin`)
4. Clique em **Salvar**.

> [!IMPORTANT]
> **Acesso a Buckets do Cloud Deploy (`Administrador do Storage`)**:
> Ao criar releases (`gcloud deploy releases create`), o Cloud Deploy cria e gerencia automaticamente um bucket de staging no Cloud Storage (com sufixo `_clouddeploy`). A Service Account precisa do papel **Administrador do Storage** (`roles/storage.admin`) para possuir a permissão `storage.buckets.get` e realizar o envio dos pacotes da release.

> [!NOTE]
> **Papel na solução**: As Permissões IAM concedem às Service Accounts de execução (`Compute SA` e `sa-gke-pipeline`) e ao agente do Cloud Build as credenciais estritas para compilar o código, gravar no repositório de imagens, gerenciar segredos, gravar logs e publicar/executar as releases no Cloud Deploy de forma totalmente autorizada.

---

## 📦 3. Provisionar Artifact Registry e Secret Manager

### 3.1 Criar Repositório no Artifact Registry
1. No menu lateral, acesse **CI/CD** > **Artifact Registry** > **Repositórios**.
2. Clique em **+ Criar Repositório**.
3. Preencha os campos:
   - **Nome**: `hello-world-repo`
   - **Formato**: `Docker`
   - **Modo**: `Padrão`
   - **Região**: `us-central1`
4. Clique em **Criar**.

### 3.2 Criar Segredo no Secret Manager
1. No menu lateral, acesse **Segurança** > **Secret Manager**.
2. Clique em **+ Criar Segredo**.
3. Preencha os campos:
   - **Nome**: `app-hello-world-secret`
   - **Valor do segredo**: `hello-world-secret-value-v1`
   - **Replicação**: `Automática`
4. Clique em **Criar Segredo**.

### 3.3 Criar Chave de Criptografia no Cloud KMS (Requerido no Console Web)
1. No menu lateral, acesse **Segurança** > **Cloud KMS**.
2. Clique em **+ Criar cadeia de chaves** (Key Ring):
   - **Nome da cadeia**: `build-keyring`
   - **Região**: `us-central1` (deve ser a mesma região da conexão)
3. Clique em **Criar**.
4. Na página da cadeia `build-keyring`, clique em **+ Criar chave**:
   - **Nome da chave**: `build-key`
   - **Finalidade**: `Criptografia/descriptografia simétrica`
5. Clique em **Criar**.

> [!IMPORTANT]
> **Por que este passo é requerido no Console Web?**  
> Ao contrário da CLI `gcloud` (que utiliza automaticamente a criptografia padrão do Google), a interface gráfica do Console GCP exige obrigatoriamente a seleção de uma chave simétrica do Cloud KMS na mesma região (`us-central1`) para proteger os tokens de acesso do GitHub no Secret Manager. Caso esta chave não seja criada previamente, a tela exibe a mensagem *"Nenhuma chave válida encontrada"* e impede a conclusão da conexão.

---

## 🔗 4. Conectar o Repositório GitHub no Cloud Build (2ª Geração)

1. No menu lateral, acesse **CI/CD** > **Cloud Build** > **Repositórios (2ª Geração)**.
2. Clique em **+ Criar Conexão de Host**.
3. Selecione o provedor **GitHub**.
4. Defina as configurações da conexão:
   - **Região**: `us-central1`
   - **Nome da conexão**: `github-conn`
   - **Criptografia (Cloud KMS)**: Clique em *Selecionar uma chave do Cloud KMS* e marque a chave `build-key` (criada no passo 3.3).
5. Clique em **Conectar**.
6. Uma janela pop-up do GitHub será aberta. Faça login e clique em **Authorize Google Cloud Build**.
7. Após o sucesso da autorização OAuth, clique em **Vincular Repositório**.
8. Selecione a conexão `github-conn` e marque o repositório **`devopsvanilla/gke-deploy`**.
9. Clique em **Vincular**.



> [!NOTE]
> **Papel na solução**: A Conexão do GitHub de 2ª Geração atua como a ponte de comunicação segura entre o repositório no GitHub e o GCP Cloud Build, permitindo que a nuvem escute os eventos de código da aplicação.

---

## 🎯 5. Criar o Gatilho (Trigger) no Cloud Build

1. No menu do **Cloud Build**, clique em **Gatilhos** (Triggers).
2. Clique em **+ Criar Gatilho**.
3. Preencha o formulário de criação:
   - **Nome**: `hello-world-trigger`
   - **Região**: `us-central1`
   - **Descrição**: `Dispara automaticamente a esteira DevSecOps ao submeter commits no repositório`
   - **Evento**: `Enviar para um ramal (Push to a branch)`
   - **Fonte (Repositório)**: Selecione `2ª geração` e a repositório `github-conn / gke-deploy`.
   - **Ramificação (Branch)**: `^(main|master)$`
   - **Arquivos incluídos (Filtro)**:
     ```text
     app/**, helm/**, pipelines/**, skaffold.yaml
     ```
   - **Configuração de Build**: Selecione **Arquivo de configuração do Cloud Build (yaml ou json)**.
   - **Local do arquivo**: `pipelines/cloudbuild.yaml`
   - **Conta de Serviço**: Selecione a Service Account padrão do Compute (`<PROJECT_NUMBER>-compute@developer.gserviceaccount.com`).
   - **Opções de Registro / Logging**: Caso o formulário solicite a opção de logs devido ao uso de Service Account personalizada, selecione **Cloud Logging somente** (*Cloud Logging only*).
   - **Variáveis de Substituição**: Adicione uma variável com **Chave**: `_TAG` e **Valor**: `v1.0.0`.
4. Clique em **Criar**.

> [!NOTE]
> **Papel na solução**: O Gatilho do Cloud Build automatiza o processo de Integração Contínua (CI). Sempre que houver um `git push` com alterações nos arquivos da aplicação, o gatilho inicia a compilação, o scan de segurança e a criação da release.

---

## 🚀 6. Configurar o Cloud Deploy (Pipeline e Target)

1. No menu lateral, acesse **CI/CD** > **Cloud Deploy**.
2. Clique em **Delivery Pipelines** (Pipelines de Entrega).
3. Caso a pipeline `hello-world-pipeline` ainda não esteja visível:
   - Abra o **Cloud Shell** (ícone `>_` no canto superior direito do Console).
   - Crie o arquivo de definição do target e pipeline e aplique:
     ```bash
     cat <<EOF > deploy-config.yaml
     apiVersion: deploy.cloud.google.com/v1
     kind: Target
     metadata:
       name: gke-target
     gke:
       cluster: projects/poc-terraform-ansible/locations/us-central1/clusters/gke-devsecops-cluster
     ---
     apiVersion: deploy.cloud.google.com/v1
     kind: DeliveryPipeline
     metadata:
       name: hello-world-pipeline
     serialPipeline:
       stages:
       - targetId: gke-target
     EOF

     gcloud deploy apply --file=deploy-config.yaml --region=us-central1
     ```

> [!NOTE]
> **Papel na solução**: O Cloud Deploy é o serviço de Entrega Contínua (CD) que gerencia o ciclo de vida das releases. Ele garante que a nova versão passe pelos estágios definidos e seja implantada de forma auditável e segura no GKE.

---

## 🧪 7. Disparar Build e Rollout no Console

### 7.1 Disparar a Compilação Manualmente
1. Vá em **Cloud Build** > **Gatilhos**.
2. Na linha do gatilho `hello-world-trigger`, clique no botão **Executar** (Run).
3. Selecione a branch `main` e clique em **Executar Gatilho**.
4. Acesse a aba **Histórico** (History) no Cloud Build para acompanhar os passos de build, scan de vulnerabilidades e criação da release.

### 7.2 Acompanhar a Entrega no Cloud Deploy
1. Acesse **Cloud Deploy** > **Delivery Pipelines**.
2. Clique em **`hello-world-pipeline`**.
3. Na visualização gráfica da pipeline, você verá a release `release-v1-0-0` avançando para o estágio `gke-target`.
4. Verifique o status indicando **Concluído** (Succeeded).

> [!NOTE]
> **Papel na solução**: O Disparo do Build e Rollout é o momento de execução da esteira. Ele gera o artefato Docker, executa a verificação de vulnerabilidades (CVE Scan), gera os manifestos via Skaffold/Helm e promove o deploy dos Pods.

---

## 🌐 Como fazer a implantação em multiplos ambientes

A orquestração de múltiplos ambientes (como `dev` $\rightarrow$ `staging` $\rightarrow$ `prod`) no **Console do GCP** é feita visualmente através do painel interativo do **Cloud Deploy**, onde é possível acompanhar o fluxo de entrega gráfica, promover releases entre estágios, analisar diffs de manifestos e aprovar implantações em ambientes críticos.

### 1. Visualização da Esteira Multi-Ambiente no Console

1. No menu lateral do Console GCP, acesse **CI/CD** > **Cloud Deploy** > **Delivery Pipelines**.
2. Clique no pipeline **`hello-world-pipeline`**.
3. Na tela principal, a interface gráfica exibirá a sequência dos estágios configurados no manifesto `clouddeploy.yaml`:
   ```text
   [ gke-dev ]  ──►  [ gke-staging ]  ──►  [ gke-prod (🔒 Requer Aprovação) ]
   ```

---

### 2. Passo a Passo de Orquestração Visual no Console Web

#### 2.1 Acompanhar o Deploy Inicial em Desenvolvimento (`dev`)
1. Quando uma nova release é gerada pelo Cloud Build, o card da release (ex: `release-v1-0-0`) aparece automaticamente no primeiro nó visual (**`gke-dev`**).
2. O ícone de status verde indicará **Concluído** (*Succeeded*) quando o rollout no cluster de Dev terminar.

#### 2.2 Promover a Release para Staging (Homologação)
1. Clique diretamente no card da release no nó `gke-dev` ou no botão **Promover** (*Promote*) localizado no topo da página.
2. Na janela pop-up de promoção:
   - **Target de Destino**: Selecione **`gke-staging`**.
   - **Parâmetros/Perfis**: Verifique as substituições de variáveis associadas ao ambiente de homologação.
3. Clique no botão **Promover** (*Promote*).
4. O Cloud Deploy iniciará a renderização e aplicação dos manifestos no cluster `gke-staging`.

#### 2.3 Promover e Aprovar a Implantação em Produção (`prod`)
1. Clique no botão **Promover** (*Promote*) a partir do nó `gke-staging` selecionando o destino **`gke-prod`**.
2. Como o estágio de Produção está configurado com `requireApproval: true`, a pipeline não aplicará os manifestos imediatamente.
3. Na visualização gráfica, o nó **`gke-prod`** exibirá um alerta amarelo com o status **Aguardando Aprovação** (*Pending Approval*).
4. **Para aprovar a implantação:**
   - Clique no rollout pendente ou na notificação de aprovação.
   - Clique em **Revisar** (*Review*) para inspecionar os alvos, a imagem Docker e o diff dos manifestos Kubernetes.
   - Clique no botão verde **Aprovar** (*Approve*).
   - O rollout será liberado imediatamente para o cluster GKE de Produção.

#### 2.4 Realizar Rollback Manual via Console
Se for identificado algum comportamento adverso no ambiente após o deploy:
1. Acesse **Cloud Deploy** > **Delivery Pipelines** > **`hello-world-pipeline`**.
2. Clique no nó do ambiente afetado (ex: `gke-prod`).
3. No painel de detalhes do Target, clique no botão **Rollback**.
4. Selecione a versão anterior aprovada e saudável da lista de releases e clique em **Rollback Target**.
5. O Cloud Deploy reverterá a carga de trabalho no GKE de forma imediata e auditada.

> [!NOTE]
> **Papel na solução**: A seção de Implantação em Múltiplos Ambientes orienta a equipe de operações a gerenciar o ciclo de vida visual de entregas contínuas no GCP Console, proporcionando visibilidade completa sobre o status de cada ambiente e controle rígido sobre aprovações em Produção.

---

## 🔍 8. Validar a Implantação no GKE

1. No menu lateral, acesse **Kubernetes Engine** > **Cargas de Trabalho** (Workloads).
2. Localize a carga de trabalho `hello-world-hello-world`.
3. Verifique se o status está **OK** (Pod rodando em modo Autopilot).
4. No menu **Serviços e Ingress**, localize `hello-world-service` e verifique o IP interno atribuído.

> [!NOTE]
> **Papel na solução**: A Validação no GKE permite visualizar graficamente no console se a aplicação está em execução (`1/1 Running`), verificar o uso de CPU/Memória dos Pods e validar o roteamento do Service Kubernetes.

---

## 🧹 9. Descomissionamento via Console

Para remover todos os recursos manualmente pelo Console:

1. **Gatilhos e Conexões do Cloud Build**:
   - Em **Cloud Build** > **Gatilhos**, selecione `hello-world-trigger` e clique em **Excluir**.
   - Em **Cloud Build** > **Repositórios (2ª Geração)**, exclua o repositório e a conexão `github-conn`.
2. **Cloud Deploy**:
   - Em **Cloud Deploy**, selecione `hello-world-pipeline` e clique em **Excluir**.
3. **Artifact Registry**:
   - Em **Artifact Registry**, selecione `hello-world-repo` e clique em **Excluir**.

> [!NOTE]
> **Papel na solução**: O Descomissionamento remove manualmente todos os recursos e esteiras de teste criados, evitando cobranças de armazenamento ou gerenciamento e mantendo a cota do GCP Free Tier.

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

