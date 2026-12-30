#!/bin/sh
# Runs the 3 logical backups now (or waits for nightlies):
# CronJobs clearml-backup-{mongodb,redis} + ES native SLM policy clearml-nightly.
set -e
cd "$(dirname "$0")/.."
[ -f .env ] || { echo "missing .env: cp params.env.example .env and fill in" >&2; exit 1; }
set -a; . ./.env; set +a
export KUBECONFIG="${KUBECONFIG:-/etc/rancher/k3s/k3s.yaml}"
ts=$(date +%Y%m%d-%H%M%S)
kubectl -n clearml create job --from=cronjob/clearml-backup-mongodb "bkp-mongo-$ts"
kubectl -n clearml create job --from=cronjob/clearml-backup-redis "bkp-redis-$ts"
./scripts/es-snapshot-init.sh --snapshot "manual-$ts"
kubectl -n clearml wait --for=condition=complete --timeout=300s "job/bkp-mongo-$ts" "job/bkp-redis-$ts"
echo "backups done: $NFS_ROOT/backups/{mongodb,redis,elasticsearch}"
