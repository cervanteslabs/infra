#!/bin/sh
# helm upgrade --install; waits for rollout. No sudo, KUBECONFIG explicit.
set -e
cd "$(dirname "$0")/.."
[ -f .env ] || { echo "missing .env: cp params.env.example .env and fill in" >&2; exit 1; }
set -a; . ./.env; set +a
export KUBECONFIG="${KUBECONFIG:-/etc/rancher/k3s/k3s.yaml}"
CHART_VERSION="${CHART_VERSION:-7.15.0}"
./scripts/render-env.sh
kubectl apply -f namespace.yml -f storageclass.yml -f .render/env/storage.yml -f .render/env/pvc.yml -f .render/env/quota.yml
helm upgrade --install clearml charts/clearml -n clearml --version "$CHART_VERSION" \
  -f .render/values.yaml -f values-secret.yaml \
  --post-renderer ./scripts/pin-node-postrender.py --wait --timeout 12m
kubectl apply -f .render/env/networkpolicy.yml -f .render/env/backups.yml
echo "deployed; run: make status"
