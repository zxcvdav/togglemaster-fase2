#!/usr/bin/env bash
# Instala o Terraform no CloudShell (fica em ~/bin, que persiste entre sessões).
set -euo pipefail
TF_VERSION="${TF_VERSION:-1.11.4}"
mkdir -p "$HOME/bin"
cd /tmp
curl -fsSLO "https://releases.hashicorp.com/terraform/${TF_VERSION}/terraform_${TF_VERSION}_linux_amd64.zip"
unzip -o "terraform_${TF_VERSION}_linux_amd64.zip" -d "$HOME/bin"
grep -q 'HOME/bin' "$HOME/.bashrc" || echo 'export PATH=$HOME/bin:$PATH' >> "$HOME/.bashrc"
export PATH="$HOME/bin:$PATH"
# O CloudShell só tem 1 GB em $HOME e o provider AWS não cabe: os plugins vão para /tmp.
grep -q 'TF_DATA_DIR' "$HOME/.bashrc" || echo 'export TF_DATA_DIR=/tmp/terraform-data' >> "$HOME/.bashrc"
terraform version
kubectl version --client
jq --version
