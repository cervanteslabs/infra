# ClearML OSS 2.0 — namespace `clearml` (cluster K3s)

Despliegue ClearML OSS 2.0 en K3s, namespace dedicado `clearml`,
todas las cargas fijadas a **${NODE_NAME}**. Sin ingress-controller ni cert-manager: exposición por
NodePort (LAN) y futuro Cloudflare Tunnel (no se modifica nada de Cloudflare aquí).

## Ficheros
| fichero | contenido |
|---|---|
| `namespace.yml` | ns `clearml` |
| `storageclass.yml` | SC `manual` (no-provisioner, Retain, Immediate) |
| `storage.yml` | 5 PV estáticos (hostPath/NFS, `claimRef`, nodeAffinity ${NODE_NAME}) |
| `pvc.yml` | 3 PVC (mongo, fileserver, backups) |
| `quota.yml` | ResourceQuota + LimitRange |
| `values.yaml` | valores Helm (requests/limits, ES mmap off, dragonfly snapshot_cron, NodePorts) |
| `values-secret.yaml` | **NO versionado** (600): claves chart + password admin (`auth.fixed_users`) |
| `values-secret.example.yaml` | plantilla sin valores |
| `params.env.example` | variables de entorno (nodo, IPs, CIDRs, rutas host); copiar a `.env` (gitignored) |
| `networkpolicy.yml` | default-deny + DNS + intra-ns + probes + app ingress LAN/dev |
| `backups.yml` | CronJobs mongodump + dragonfly dfs tar |
| `scripts/` | generate-secrets, fetch-chart, render-env, render, deploy, status, backup, es-snapshot-init, restore, secret-scan, pin-node-postrender |
| `Makefile` | `secrets chart lint render validate deploy status backup scan` |
| `docs/deployment.md` | requisitos, pasos, orden de apply, versiones, rollback |
| `docs/` | arquitectura, instalación, storage, red, seguridad, backup, recuperación, inventario GPUs |

## Uso
```
cp params.env.example .env   # rellenar NODE_NAME/NODE_IP/LAN_CIDR/TAILNET_CIDR/DATA_ROOT/NFS_ROOT/TUNNEL_NS (gitignored)
make chart        # helm pull clearml 7.15.0 -> charts/ (gitignored)
./scripts/render-env.sh  # sustituye ${VARS} de .env -> .render/values.yaml + .render/env/*.yml
make secrets      # regenera values-secret.yaml + .admin-credentials (600)
make validate     # helm lint + helm template + kubectl apply --dry-run=server
make deploy       # helm upgrade --install + NetPol + CronJobs
make status
make backup
./scripts/restore.sh mongo|es|redis ...
```
Primer acceso UI: `http://${NODE_IP}:30035` usuario `admin`, password en `.admin-credentials`
(no versionado, `<repo>/kubernetes/clearml/.admin-credentials`).

Limitaciones y riesgos conocidos: `docs/security.md` y `docs/architecture.md` (§Limitaciones).
