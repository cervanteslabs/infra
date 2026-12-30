# Almacenamiento

Regla: **nada de bases de datos en NFS** (`${NFS_ROOT}` en TrueNAS tiene `sync=disabled`). DBs en NVMe local
de ${NODE_NAME} (`/home`). Artefactos y backups en NFS (grandes, 244Gi libres).

## SC
`manual`: provisioner `kubernetes.io/no-provisioner`, reclaimPolicy `Retain`, volumeBindingMode `Immediate`.
No se usa `local-path` (root FS de slave-0 solo 17Gi libres).

## PV estáticos (todos nodeAffinity ${NODE_NAME}, claimRef explícito)
| PV | cap | hostPath | PVC | uso |
|---|---|---|---|---|
| clearml-mongodb-pv | 15Gi | ${DATA_ROOT}/mongodb | clearml-mongodb-pvc | Mongo data |
| clearml-elasticsearch-pv | 20Gi | ${DATA_ROOT}/elasticsearch | clearml-elastic-master-clearml-elastic-master-0 | ES data |
| clearml-redis-pv | 5Gi | ${DATA_ROOT}/redis | clearml-data-clearml-dragonfly-0 | Dragonfly DFS snapshots |
| clearml-fileserver-pv | 50Gi | ${NFS_ROOT}/fileserver | clearml-fileserver-pvc | artefactos ClearML |
| clearml-backups-pv | 60Gi | ${NFS_ROOT}/backups | clearml-backups-pvc | dumps mongo/redis/ES |

Ojo nombres: el PVC de ES lo genera el chart como `clearml-elastic-master-clearml-elastic-master-0`
(StatefulSet + volumeClaimTemplate duplican nombre). Documentado y con claimRef correcto.

Dirs en ${NODE_NAME}: `${DATA_ROOT}/{mongodb,elasticsearch,redis}` `0777` (ES corre uid 1000, mongo 1001,
dragonfly `dfly`); `${NFS_ROOT}/{config,fileserver,backups/{mongodb,elasticsearch,redis},manifests}`.
`0777` requerido por los UIDs de las imágenes (no root unificado); mitigado con nodeSelector único y sin NodePort.

## Sizing real
- `/home` slave-0: 160Gi totales, ~10Gi usados (datos ClearML < 1Gi hoy).
- `${NFS_ROOT}`: 244Gi libres; artefacto de prueba ocupa KB.
- Root de slave-0 al 81% → por eso SC `manual` con hostPath en `/home`, no `local-path`.
