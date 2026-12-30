# Recuperación (DR)

Restaurar SIEMPRE a destino explícito; nunca por defecto sobre datos vivos.

## Mongo
```
kubectl -n clearml scale deploy clearml-apiserver --replicas=0   # opcional: parar escritores
A=/backup/mongodb/clearml-<ts>.archive.gz
./scripts/restore.sh mongo "$A" backend.* backend.*
kubectl -n clearml scale deploy clearml-apiserver --replicas=1
```
Otro destino (drill): `./scripts/restore.sh mongo "$A" backend.* drill.*` → crear DB `drill`, verificar, borrar.
Lección del drill: `mongorestore --nsFrom='backend.*'` NO renombra la DB `auth` (usuarios/servidores);
si se restaura a un namespace de prueba usar `--nsInclude` o añadir `auth.*` → `drillauth.*`.
Drill realizado: 125 docs restaurados, 61 tareas, 2 usuarios, DB `drill` borrada después.
Si se restaura sobre `backend` vivo: `clearml` debe estar parado o duplicará/omitrá docs de índice único.

## Elasticsearch
```
curl -sS http://localhost:9200/_cat/indices                        # (exec en pod)
./scripts/restore.sh es <snapshot> <index> [nuevo-indice]          # rename → no pisar vivo
./scripts/restore.sh es verify-test events-log-
```
Restauración completa (pisando): parar apiserver/webserver, borrar índices `events-*` y
`queue_metrics_*`, restaurar snapshot con `include_global_state:false`, `"indices":"*"` (sin rename),
reiniciar apiserver (reindexado lo hace apiserver al detectar ES vacío/versión).
Drill realizado: `events-log-` → `drill_events-log-` (2113 docs), borrado, cluster `green`.

## Dragonfly
```
kubectl -n clearml scale sts clearml-dragonfly --replicas=0
# copiar ${NFS_ROOT}/backups/redis/<tar.gz> -> ${DATA_ROOT}/redis en ${NODE_NAME} y descomprimir
kubectl -n clearml scale sts clearml-dragonfly --replicas=1   # carga DFS de --dir=/data
```
Pérdida sin backup: solo colas/caché.

## Desastre del nodo ${NODE_NAME}
1. Los PV `manual` con `Retain` y hostPath en ese nodo NO se montan en otro nodo (nodeAffinity).
2. Recrear nodo o recuperar `/home` es requisito para Mongo/ES/Redis (viven solo ahí).
3. En nodo nuevo: recrear dirs, `kubectl apply` base manifests, y para cada PV borrar la línea
   `claimRef`/nodeAffinity → apuntar al nuevo hostname o recrear PV con `kubectl apply`:
   PV y PVC quedan Retained/Released y deben re-vincularse (borrar PVC y PV, recrear con mismo nombre y datos).
4. Artefactos/backups en NFS (`${NFS_ROOT}`) sobreviven al nodo: pérdida = solo artefactos posteriores al
   último backup (ClearML registra URIs; artefactos no tienen dump propio → copiar `${NFS_ROOT}/fileserver`).

## Orden de arranque recomendado
Mongo/ES/Dragonfly → apiserver → webserver/fileserver. El chart arranca todo junto; readiness tolera el orden.
