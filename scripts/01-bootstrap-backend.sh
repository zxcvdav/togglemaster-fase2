#!/usr/bin/env bash
# Cria o bucket S3 do estado remoto (uma única vez) e gera terraform/backend.hcl.
# Este bucket é a ÚNICA coisa criada fora do Terraform (problema do ovo e da galinha).
set -euo pipefail
REGION="${AWS_REGION:-us-east-1}"
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
BUCKET="togglemaster-tfstate-${ACCOUNT_ID}"

if ! aws s3api head-bucket --bucket "$BUCKET" 2>/dev/null; then
  if [ "$REGION" = "us-east-1" ]; then
    aws s3api create-bucket --bucket "$BUCKET" --region "$REGION"
  else
    aws s3api create-bucket --bucket "$BUCKET" --region "$REGION" \
      --create-bucket-configuration LocationConstraint="$REGION"
  fi
fi

aws s3api put-bucket-versioning --bucket "$BUCKET" --versioning-configuration Status=Enabled
aws s3api put-public-access-block --bucket "$BUCKET" \
  --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true

cat > "$(dirname "$0")/../terraform/backend.hcl" <<HCL
bucket       = "${BUCKET}"
key          = "togglemaster/terraform.tfstate"
region       = "${REGION}"
encrypt      = true
use_lockfile = true
HCL

echo "Bucket: $BUCKET"
echo "Gerado terraform/backend.hcl. Agora: cd terraform && terraform init -backend-config=backend.hcl"
