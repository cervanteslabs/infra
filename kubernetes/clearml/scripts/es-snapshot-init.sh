#!/bin/sh
# Registers ES fs snapshot repo (path /usr/share/elasticsearch/backup) + SLM policy
# clearml-nightly (02:30 daily, expire 14d, min_count 3, max_count 14). Idempotent.
# Optional: --snapshot <name> takes a snapshot now and waits.
set -e
cd "$(dirname "$0")/.."
[ -f .env ] || { echo "missing .env: cp params.env.example .env and fill in" >&2; exit 1; }
set -a; . ./.env; set +a
export KUBECONFIG="${KUBECONFIG:-/etc/rancher/k3s/k3s.yaml}"
ES=http://localhost:9200
run() { kubectl -n clearml exec clearml-elastic-master-0 -- curl -sS -m 120 "$@"; }
run -XPUT "$ES/_snapshot/clearml_backup" -H 'Content-Type: application/json' \
  -d '{"type":"fs","settings":{"location":"/usr/share/elasticsearch/backup","compress":true}}' >/dev/null
run -XPUT "$ES/_slm/policy/clearml-nightly" -H 'Content-Type: application/json' \
  -d '{"schedule":"0 30 2 * * ?","name":"<clearml-nightly-{now/d}>","repository":"clearml_backup","config":{"indices":["*"],"include_global_state":false,"ignore_unavailable":true},"retention":{"expire_after":"14d","min_count":3,"max_count":14}}' >/dev/null
if [ "$1" = "--snapshot" ]; then
  run -XPUT "$ES/_snapshot/clearml_backup/$2?wait_for_completion=true" | tail -c 200
fi
echo "ES repo clearml_backup + SLM policy clearml-nightly OK"
