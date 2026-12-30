#!/bin/sh
# Source .env and substitute ${VARS} in manifests -> .render/env/*.yml, values -> .render/values.yaml
set -e
cd "$(dirname "$0")/.."
[ -f .env ] || { echo "missing .env: cp params.env.example .env and fill in"; exit 1; }
set -a; . ./.env; set +a
mkdir -p .render/env
for f in storage.yml pvc.yml quota.yml networkpolicy.yml backups.yml storageclass.yml namespace.yml; do
  envsubst '${NODE_NAME} ${NODE_IP} ${LAN_CIDR} ${TAILNET_CIDR} ${DATA_ROOT} ${NFS_ROOT} ${TUNNEL_NS}' < "$f" > ".render/env/$f"
done
envsubst '${NODE_NAME} ${NODE_IP} ${LAN_CIDR} ${TAILNET_CIDR} ${DATA_ROOT} ${NFS_ROOT} ${TUNNEL_NS}' < values.yaml > .render/values.yaml
echo "rendered .render/env/*.yml + .render/values.yaml"
