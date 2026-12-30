#!/bin/sh
# helm template with the node-pinning post-renderer. Out: .render/clearml.yaml
set -e
cd "$(dirname "$0")/.."
[ -f .env ] || { echo "missing .env: cp params.env.example .env and fill in" >&2; exit 1; }
set -a; . ./.env; set +a
export KUBECONFIG="${KUBECONFIG:-/etc/rancher/k3s/k3s.yaml}"
./scripts/render-env.sh
helm template clearml charts/clearml -n clearml \
  -f .render/values.yaml -f values-secret.yaml \
  --post-renderer ./scripts/pin-node-postrender.py > .render/clearml.yaml
test "$(grep -c "kubernetes.io/hostname: $NODE_NAME" .render/clearml.yaml)" -ge 7
! grep -q 'configure-sysctl' .render/clearml.yaml
echo "rendered .render/clearml.yaml (7 workloads pinned, configure-sysctl stripped)"
