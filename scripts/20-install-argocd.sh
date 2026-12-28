#!/usr/bin/env bash
# Instala metrics-server (para o HPA) e o ArgoCD; expõe a UI e aplica o ApplicationSet.
# Antes de rodar: o repo GitOps precisa estar clonado em ~/togglemaster-gitops (ou defina APPSET).
set -euo pipefail
cd "$(dirname "$0")/.."

kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml

# Nginx Ingress (mesma versão da fase 2)
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.15.1/deploy/static/provider/aws/deploy.yaml
sleep 30
kubectl wait --namespace ingress-nginx --for=condition=ready pod \
  --selector=app.kubernetes.io/component=controller --timeout=240s

kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -n argocd --server-side --force-conflicts \
  -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

kubectl -n argocd rollout status deploy/argocd-server --timeout=300s
kubectl -n argocd patch svc argocd-server -p '{"spec":{"type":"LoadBalancer"}}'

kubectl apply -f "${APPSET:-$HOME/togglemaster-gitops/argocd/applicationset.yaml}"

echo "Aguardando o endereço do LoadBalancer (1 a 3 min)..."
for i in $(seq 1 30); do
  HOST="$(kubectl -n argocd get svc argocd-server -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')"
  [ -n "$HOST" ] && break
  sleep 10
done
echo "ArgoCD UI : https://${HOST}   (usuário: admin)"
echo -n "Senha     : "
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d; echo
