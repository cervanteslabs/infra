# Backups

Destino: PVC `clearml-backups-pvc` → NFS `${NFS_ROOT}/backups/{mongodb,elasticsearch,redis}`.
Ningún backup copia ficheros vivos de DB (lógico/nativo).

| qué | método | cuándo | retención | fichero |
|---|---|---|---|---|
| MongoDB | `mongodump --archive --gzip` (CronJob `clearml-backup-mongodb`) | 02:20 diario | 7 días (`find -mtime +7 -delete`) | `mongodb/clearml-<ts>.archive.gz` |
| Elasticsearch | snapshot nativo fs repo `clearml_backup` + SLM `clearml-nightly` | 02:30 diario (`0 30 2 * * ?`) | `expire_after 14d`, min_count 3, max_count 14 | `/usr/share/elasticsearch/backup` (mismo PVC) |
| Dragonfly | snapshot DFS nativo (`--snapshot_cron=*/15 * * * *`) + tar a backups (CronJob `clearml-backup-redis`) | 02:15 diario | 7 días | `redis/clearml-<ts>.tar.gz` |
| Config/manifests | repo Git `<repo>/kubernetes/clearml` + Backrest/restic del NAS | continuo / plan backrest | según backrest | `${NFS_ROOT}/{config,manifests}` |

Detalle dragonfly: escribe `clearml-0000.dfs`/`clearml-summary.dfs` en `${DATA_ROOT}/redis` (formato DFS,
`--dbfilename` sin extensión `.rdb` — dragonfly rechaza `.rdb` con DFS snapshots). Redis solo guarda
colas/caché: pérdida = tareas no reanudadas, no pérdida de artefactos.
ES SLM se registra con `scripts/es-snapshot-init.sh` (idempotente).

Backrest/restic (<master-node>, `<backrest-host>:9898`, repo `<restic-repo>` sincronizado a
TrueNAS): el plan actual `<master-node>-daily` usa `--one-file-system` y **no cubre** `${NFS_ROOT}`.
**Pendiente** añadir plan (o incluir paths) para `${NFS_ROOT}/{backups,config,manifests}`;
requiere editar `<backrest-config.json>` → pedir OK al operador. Mientras tanto los backups
viven en NFS (mismo pool que TrueNAS replica; NAS es el propio servidor NFS → copia off-node real solo vía
restic cuando se añada plan).

## Comprobar
```
make backup       # lanza los 3 ahora (jobs + snapshot ES manual)
ls -la ${NFS_ROOT}/backups/{mongodb,redis,elasticsearch}
```
Resultados verificados hoy: mongodump 465KB gz OK; redis tar.gz 671B OK; ES snapshot `verify-test` SUCCESS
(6 shards, 0 fallos).
