# Instalación e IaC

## Requisitos
- Acceso a <master-node>; `KUBECONFIG=/etc/rancher/k3s/k3s.yaml` (helm sin esto cae a localhost:8080).
- `helm` v3.17.2, `kubectl`, `python3`, conexión a registries (docker.io, docker.elastic.co, dragonflydb).
- Repo: git interno (Gitea privado), copia publicada en `kubernetes/clearml/`.

## Pasos (reproducible)

Nota: <master-node> NO tiene `make` instalado (verificado). O bien `dnf install -y make`, o ejecutar los
scripts equivalentes directamente: `scripts/fetch-chart.sh`, `helm lint`, `scripts/render.sh`,
kubectl apply --dry-run=server (ver `scripts/deploy.sh`), `scripts/status.sh`, `scripts/backup.sh`, `scripts/secret-scan.sh`.
```
cd <repo>/kubernetes/clearml
cp params.env.example .env # NODE_NAME, NODE_IP, LAN_CIDR, TAILNET_CIDR, DATA_ROOT, NFS_ROOT, TUNNEL_NS (gitignored)
make chart                 # helm pull clearml 7.15.0 desde https://clearml.github.io/clearml-helm-charts -> charts/ (gitignored)
make secrets               # si no hay values-secret.yaml (genera 9 claves hex40 + password admin)
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
make validate              # helm lint + helm template + server dry-run
make deploy                # kubectl apply bases + helm upgrade --install --wait + NetPol + CronJobs
./scripts/es-snapshot-init.sh   # idempotente: repo fs + SLM policy
make status
```
Orden de apply manual (equivalente a deploy.sh), tras `./scripts/render-env.sh` (sustituye `${VARS}` de `.env` en `.render/env/*.yml` y `.render/values.yaml`):
1. `namespace.yml` 2. `storageclass.yml` (`manual`) 3. `.render/env/storage.yml` (5 PV) 4. `.render/env/pvc.yml` (3 PVC)
5. `.render/env/quota.yml` 6. `helm upgrade --install ... -f .render/values.yaml --post-renderer ./scripts/pin-node-postrender.py`
7. `.render/env/networkpolicy.yml` 8. `.render/env/backups.yml`

## Versiones fijadas
Chart `clearml-7.15.0` (appVersion 2.0). Subcharts: mongodb 13.18.5, elasticsearch 7.17.3, dragonfly v1.36.0.
Imágenes: ver `docs/architecture.md`. Override de repo mongodb a `bitnamilegacy` porque `bitnami/*` ya no
publica tags antiguos; tag fijado `6.0.10-debian-11-r8`.

## Rollback
```
helm -n clearml history clearml            # rev actual (6)
helm -n clearml rollback clearml <rev>     # vuelve a valores/secretos previos del release
```
Notas: `additionalConfigs` (password admin) viaja en `clearml-apiserver-conf` ConfigMap; si cambia solo
el contenido de un ConfigMap, helm no reinicia pods → `kubectl -n clearml rollout restart deploy/clearml-apiserver`.
No borrar PVC/PV al rollback: datos viven en PV `manual` con `Retain`.
