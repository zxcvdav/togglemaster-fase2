#!/usr/bin/env bash
# Cria os Secrets do Kubernetes a partir dos outputs do Terraform.
# Nenhuma credencial vai para o Git: os valores nascem no Terraform e vão direto ao cluster.
# Uso:  MASTER_KEY=<chave-admin> ./scripts/10-create-secrets.sh
#       SERVICE_API_KEY=<chave-do-evaluation> (opcional na 1ª vez; veja o GUIA, passo 9)
set -euo pipefail
cd "$(dirname "$0")/../terraform"

: "${MASTER_KEY:?Defina MASTER_KEY (chave admin do auth-service)}"
SERVICE_API_KEY="${SERVICE_API_KEY:-trocar-depois}"

OUT="$(terraform output -json)"
USER_DB="$(jq -r '.rds_username.value' <<<"$OUT")"
REDIS="$(jq -r '.redis_endpoint.value' <<<"$OUT")"
SQS_URL="$(jq -r '.sqs_queue_url.value' <<<"$OUT")"

db_url() { # $1 = auth|flag|targeting
  local host pass name
  host="$(jq -r ".rds_endpoints.value.$1" <<<"$OUT")"
  pass="$(jq -r ".rds_passwords.value.$1" <<<"$OUT")"
  name="$(jq -r ".rds_db_names.value.$1" <<<"$OUT")"
  echo "postgres://${USER_DB}:${pass}@${host}:5432/${name}?sslmode=require"
}

for ns in auth flags targeting evaluation analytics; do
  kubectl create namespace "$ns" --dry-run=client -o yaml | kubectl apply -f -
done

apply_secret() { # namespace, nome, args...
  local ns="$1" name="$2"; shift 2
  kubectl -n "$ns" create secret generic "$name" "$@" --dry-run=client -o yaml | kubectl apply -f -
}

apply_secret auth       auth-secret       --from-literal=DATABASE_URL="$(db_url auth)" --from-literal=MASTER_KEY="$MASTER_KEY"
apply_secret flags      flags-secret      --from-literal=DATABASE_URL="$(db_url flag)"
apply_secret targeting  targeting-secret  --from-literal=DATABASE_URL="$(db_url targeting)"
apply_secret evaluation evaluation-secret --from-literal=REDIS_URL="redis://${REDIS}:6379" \
                                          --from-literal=AWS_SQS_URL="$SQS_URL" \
                                          --from-literal=SERVICE_API_KEY="$SERVICE_API_KEY"
apply_secret analytics  analytics-secret  --from-literal=AWS_SQS_URL="$SQS_URL"

echo "Secrets criados:"
kubectl get secrets -A | grep -E '(auth|flags|targeting|evaluation|analytics)-secret'
