#!/bin/sh
set -e
cd "$(dirname "$0")/.."
[ -f .env ] || { echo "missing .env: cp params.env.example .env and fill in" >&2; exit 1; }
set -a; . ./.env; set +a
export KUBECONFIG="${KUBECONFIG:-/etc/rancher/k3s/k3s.yaml}"
helm list -n clearml
kubectl -n clearml get pods,pvc,svc -o wide
kubectl -n clearml get resourcequota clearml-quota -o jsonpath='{.status.used}{"\n"}'
