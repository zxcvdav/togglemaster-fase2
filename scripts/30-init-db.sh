#!/usr/bin/env bash
# Roda o init.sql de cada serviço no RDS correspondente, de dentro do cluster
# (o RDS está em subnet privada, então não dá para acessar do CloudShell).
# Uso: ./scripts/30-init-db.sh auth      ./auth-service/db/init.sql
#      ./scripts/30-init-db.sh flag      ./flag-service/db/init.sql
#      ./scripts/30-init-db.sh targeting ./targeting-service/db/init.sql
set -euo pipefail
KEY="$1"; SQL="$2"
cd "$(dirname "$0")/../terraform"
OUT="$(terraform output -json)"
HOST="$(jq -r ".rds_endpoints.value.$KEY" <<<"$OUT")"
PASS="$(jq -r ".rds_passwords.value.$KEY" <<<"$OUT")"
NAME="$(jq -r ".rds_db_names.value.$KEY" <<<"$OUT")"
USER_DB="$(jq -r '.rds_username.value' <<<"$OUT")"
cd - >/dev/null

kubectl run "psql-init-$KEY" --rm -i --restart=Never --image=postgres:16 \
  --env="PGPASSWORD=$PASS" -- psql -h "$HOST" -U "$USER_DB" -d "$NAME" < "$SQL"
