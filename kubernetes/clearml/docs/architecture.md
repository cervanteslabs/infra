# Arquitectura

## Componentes (chart `clearml-7.15.0`, appVersion 2.0)
| workload | tipo | imagen | réplicas | recursos req → lim |
|---|---|---|---|---|
| clearml-apiserver | Deployment | docker.io/allegroai/clearml:2.0.0-613 | 1 | 200m/512Mi → 1000m/1536Mi |
| clearml-apiserver-asyncdelete | Deployment | docker.io/allegroai/clearml:2.0.0-613 | 1 | 50m/128Mi → 200m/256Mi |
| clearml-webserver | Deployment | docker.io/allegroai/clearml:2.0.0-613 | 1 | 50m/128Mi → 300m/512Mi |
| clearml-fileserver | Deployment | docker.io/allegroai/clearml:2.0.0-613 | 1 | 50m/128Mi → 300m/512Mi |
| clearml-mongodb | Deployment (subchart bitnami mongodb 13.18.5) | docker.io/bitnamilegacy/mongodb:6.0.10-debian-11-r8 | 1 | 100m/256Mi → 500m/1Gi |
| clearml-elastic-master | StatefulSet (subchart elasticsearch 7.17.3) | docker.elastic.co/elasticsearch/elasticsearch:7.17.3 | 1 | 200m/1Gi → 1000m/2Gi (heap -Xmx1g) |
| clearml-dragonfly | StatefulSet (subchart dragonfly v1.36.0) | docker.dragonflydb.io/dragonflydb/dragonfly:v1.36.0 | 1 | 50m/128Mi → 300m/512Mi |

Backups: CronJob `clearml-backup-mongodb` (bitnamilegacy/mongodb image), CronJob `clearml-backup-redis`
(busybox:1.36.1), SLM nativo de ES (sin CronJob).

## Flujo
```
SDK cliente (externo, GPU)  ──►  :30036 apiserver ──► Mongo (tareas/usuarios/proyectos)
   │                                 │                └► Elasticsearch (eventos, métricas, plots)
   └── artefactos ──► :30037 fileserver ──► NFS ${NFS_ROOT}/fileserver
Navegador ──► :30035 webserver ──► apiserver (proxy /api) + fileserver
apiserver ──► :6379 dragonfly (colas/caché)
```
Sin entrenamiento en el cluster: máquinas GPU externas registran agentes/SDK. Framework-agnóstico
(PyTorch → JAX): ClearML solo guarda métricas/artefactos/plots.

## Fijado de nodo
`scripts/pin-node-postrender.py` inyecta `nodeSelector: kubernetes.io/hostname: ${NODE_NAME}` en los 7
workloads (el chart no expone nodeSelector en `apiserver-asyncdelete`) y **elimina** el initContainer
privilegiado `configure-sysctl` de ES (escribiría `vm.max_map_count=262144` global en el host).
ES usa `node.store.allow_mmap: false` (host tiene `vm.max_map_count=65530`).

## Cuotas
ResourceQuota `clearml-quota`: requests.cpu 3, requests.memory 6Gi, limits.cpu 6, limits.memory 10Gi,
pods 20, pvc 8, storage 200Gi, nodeports 3, loadbalancers 0.
LimitRange: defaults 50m/128Mi (lim 500m/512Mi), max 2cpu/3Gi, min 10m/32Mi.
Uso real tras despliegue: requests 850m/2688Mi, limits 4400m/7680Mi, pods 7, pvc 5, 150Gi, nodeports 3.

## Limitaciones
- 1 réplica por componente: sin HA. ES chart `minimumMasterNodes: 2` con 1 pod → quorum formalmente roto;
  con 1 nodo el cluster arranca y opera (green) pero no tolera fallos — aceptado.
- Chart no define startup probes (solo readiness/liveness) → arranque lento de apiserver (~2 min) puede
  provocar reinicios durante ventanas de fallo; readiness tcp:8008 protege el tráfico.
- Sin ingress-controller/cert-manager: URLs en LAN `${NODE_IP}`; cambiar a dominio túnel cuando operador decida.
- NVMe de ${NODE_NAME} con `percentage_used 100%` (vida nominal heredada, spare 100%, media_errors 0):
  las DB escriben en `${DATA_ROOT}` (NVMe). Vigilar S.M.A.R.T.; candidato a reemplazo no urgente.
- NFS `${NFS_ROOT}` tiene `sync=disabled` en TrueNAS: corte de luz en NAS puede perder escrituras
  recientes (artefactos, backups ES). Aceptado y documentado; DBs NO viven en NFS.
