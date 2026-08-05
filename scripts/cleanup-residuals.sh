#!/usr/bin/env bash
# ==============================================================================
# Script de Varredura e Limpeza de Recursos Residuais no GCP
# ==============================================================================
# Este script identifica e remove buckets de armazenamento temporários auto-gerados
# por serviços do GCP (como Cloud Build e Cloud Deploy) após descomissionar a stack.
# ==============================================================================

set -eo pipefail

PROJECT_ID="${PROJECT_ID:-poc-terraform-ansible}"

echo "=== Verificando Recursos Residuais no GCP Projeto: ${PROJECT_ID} ==="

# Padrões conhecidos de buckets auto-gerados fora da gestão do Terraform
PATTERNS=(
  "*_clouddeploy"
  "${PROJECT_ID}_cloudbuild"
  "*.deploy-artifacts.${PROJECT_ID}.appspot.com"
)

FOUND_BUCKETS=()

echo "1. Procurando buckets GCS auto-gerados..."
for pattern in "${PATTERNS[@]}"; do
  matching_buckets=$(gcloud storage buckets list --project="${PROJECT_ID}" --filter="name ~ ${pattern}" --format="value(name)" 2>/dev/null || true)
  if [ -n "${matching_buckets}" ]; then
    while IFS= read -r b; do
      if [ -n "$b" ]; then
        FOUND_BUCKETS+=("$b")
      fi
    done <<< "${matching_buckets}"
  fi
done

if [ ${#FOUND_BUCKETS[@]} -eq 0 ]; then
  echo "✔ Nenhum bucket residual encontrado."
else
  echo "⚠️ Buckets residuais encontrados:"
  for b in "${FOUND_BUCKETS[@]}"; do
    echo "  • gs://${b}"
  done

  echo ""
  read -p "Deseja excluir esses buckets residuais permanentemente? (s/N): " CONFIRM
  if [[ "${CONFIRM}" =~ ^[Ss]$ ]]; then
    for b in "${FOUND_BUCKETS[@]}"; do
      echo "Removendo gs://${b}..."
      gcloud storage rm --recursive "gs://${b}" --quiet || true
    done
    echo "✔ Limpeza de buckets concluída."
  else
    echo "Operação de exclusão de buckets cancelada pelo usuário."
  fi
fi

echo "=== Varredura concluída ==="
