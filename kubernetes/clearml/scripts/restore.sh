#!/bin/sh
# DR restore helper. Explicit target required: no default touches live data.
#   restore.sh mongo <archive.gz> [nsFrom backend.*] [nsTo backend.*]
#   restore.sh es <snapshot-name> <index> [<new-name>]
#   restore.sh redis      (prints manual procedure)
set -e
cd "$(dirname "$0")/.."
[ -f .env ] || { echo "missing .env: cp params.env.example .env and fill in" >&2; exit 1; }
set -a; . ./.env; set +a
export KUBECONFIG="${KUBECONFIG:-/etc/rancher/k3s/k3s.yaml}"
case "$1" in
  mongo)
    A="$2"; FROM="${3:-backend.*}"; TO="${4:-backend.*}"
    [ -n "$A" ] || { echo "usage: restore.sh mongo <archive.gz> [nsFrom] [nsTo]"; exit 2; }
    J=$(python3 - "$A" "$FROM" "$TO" <<'PYX'
import json,os,sys
a,f,t=sys.argv[1:4]
print(json.dumps({"spec":{"restartPolicy":"Never","nodeSelector":{"kubernetes.io/hostname":os.environ["NODE_NAME"]},
 "containers":[{"name":"restore","image":"docker.io/bitnamilegacy/mongodb:6.0.10-debian-11-r8",
  "command":["mongorestore","--host=clearml-mongodb.clearml:27017","--archive="+a,"--gzip","--nsFrom="+f,"--nsTo="+t],
  "volumeMounts":[{"name":"b","mountPath":"/backup"}]}],
 "volumes":[{"name":"b","persistentVolumeClaim":{"claimName":"clearml-backups-pvc"}}]}}))
PYX
)
    N="bkp-restore-$(date +%H%M%S)"
    kubectl -n clearml run "$N" --image=docker.io/bitnamilegacy/mongodb:6.0.10-debian-11-r8 --restart=Never --overrides="$J"
    kubectl -n clearml wait --for=condition=complete --timeout=300s "pod/$N" || kubectl -n clearml logs "$N"
    ;;
  es)
    SNAP="$2"; IDX="$3"; NEW="${4:-}"
    [ -n "$SNAP" ] && [ -n "$IDX" ] || { echo "usage: restore.sh es <snapshot> <index> [new-name]"; exit 2; }
    BODY=$(python3 - "$IDX" "$NEW" <<'PYX'
import json,os,sys
i,n=sys.argv[1:3]
b={"indices":i,"include_global_state":False,"index_settings":{"number_of_replicas":0}}
if n: b.update({"rename_pattern":"(.+)","rename_replacement":n})
print(json.dumps(b))
PYX
)
    kubectl -n clearml exec clearml-elastic-master-0 -- curl -sS -m 300 -XPOST \
      "http://localhost:9200/_snapshot/clearml_backup/$SNAP/_restore?wait_for_completion=true" \
      -H 'Content-Type: application/json' -d "$BODY" | tail -c 300
    ;;
  redis)
    echo "1) kubectl -n clearml scale sts clearml-dragonfly --replicas=0"
    echo "2) copy $NFS_ROOT/backups/redis/<tar.gz> into $DATA_ROOT/redis on $NODE_NAME"
    echo "3) kubectl -n clearml scale sts clearml-dragonfly --replicas=1  (DFS loads from /data)"
    ;;
  *) echo "usage: restore.sh mongo|es|redis ..."; exit 2 ;;
esac
