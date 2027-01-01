# Mapa de credenciales (sin secretos)

Ubicaciones, permisos y rotación. Nunca se documenta el valor.

| Credencial | Dónde vive | Permisos | Rotación |
|---|---|---|---|
| Claves ClearML del agente supervisado (`CLEARML_ACCESS_KEY`/`CLEARML_SECRET_KEY`) | Entorno privado al ejecutar `maritornes install`; escritas en `~/.config/maritornes/clearml.conf` (`chmod 600`), nunca en repo ni logs | Agente ClearML del nodo: consume tareas de la cola aprobada y lee artefactos. En OSS no hay RBAC por cola: un nodo podría ver tareas ajenas (riesgo abierto, ADR-0012) | Rotar en ClearML y regenerar `clearml.conf`; retirar credenciales al dar de baja el nodo |
| Claves ClearML del piloto legado (`CLEARML_ACCESS_KEY`/`CLEARML_SECRET_KEY`) | `Maritornes/.env` en el host del nodo (gitignored, modo `provision-gpu-worker.sh`) | Cuenta personal del contribuidor: cola propia del piloto | Rotación previa al retiro del modo piloto (abajo); no coexistir con el agente supervisado |
| Claves admin ClearML (`apiserverKey`/`apiserverSecret`, `secureAuthTokenSecret`, `testUser*`) | `kubernetes/clearml/values-secret.yaml` (gitignored, 600); generadas por `scripts/generate-secrets.sh` | Administración del servidor OSS | Regenerar con `make secrets` + `make deploy` autorizado |
| Password admin UI ClearML | `kubernetes/clearml/.admin-credentials` (gitignored, no versionado) | Acceso web admin | Igual que arriba |
| Token de túnel Cloudflare | Secret K8s del conector + variable/Terraform (fuera de Git) | Crear túneles y servir los hostnames configurados | Rotar en Cloudflare, actualizar Secret, reiniciar conector (runbook `credential-rotation.md`) |
| Access Service Token (`CF-Access-Client-Id`/`Secret`) | Terraform state/secret store; desactivado por defecto | Hostnames con política `non_identity` | `client_secret_version++`, fijar `previous_client_secret_expires_at`, actualizar consumidores, revocar anterior |
| Cloudflare API Token | `infra/.env` (gitignored) / gestor de secretos | Permisos mínimos de zona/account para Terraform | Crear nuevo mínimo, actualizar, revocar viejo |
| `CERVANTESLABS_TOKEN`, `HETZNER_TOKEN` | `~/.config/quijote/cervanteslabs.env` (600) | Llamadas auxiliares de sondeo | No versionar; rotar en origen si se exponen |
| **CA interna de nodos** (futura) | Secret K8s `cervantes-compute-node-ca` (claves `ca.key`, `ca.crt`), montado solo en el pod de Ventero | Firma de CSR de nodos Maritornes | 10 años; rotación documentada en `docs/runbooks/node-mtls.md`; la clave nunca sale del Secret |
| **Credenciales de nodo** | Solo en el host del contribuidor: clave ECDSA P-256 para CSR en `~/.local/state/maritornes/identity/` (0700/0600) | Identidad mTLS; CSR de renovación | Renovación por `POST /api/v1/node/renew` (cert 30 días, solapamiento limitado) |
| Revocación de certificados de nodo | `node_credentials.revoked_at` en PostgreSQL de Ventero | Revocación inmediata en cada petición | No depende de Cloudflare |

## Aprovisionamiento de la CA (pendiente, no aplicado)

```bash
# En un host autorizado, nunca en Git
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes \
  -keyout ca.key -out ca.crt -days 3650 -subj "/CN=CervantesLabs Maritornes Node CA"
kubectl -n <ns> create secret generic cervantes-compute-node-ca \
  --from-file=ca.key --from-file=ca.crt
rm -f ca.key ca.crt
```

`MARITORNES_CA_KEY`/`MARITORNES_CA_CERT` se montan desde ese Secret en el pod de
Ventero (ver `ventero/deploy/helm/cervantes-compute/`).

## Runbook: rotación previa al retiro del modo piloto

1. Confirmar que el nodo Israfel ya no tiene el daemon `clearml-agent` activo
   (`systemctl --user is-active clearml-agent` → inactive).
2. Archivar evidencia de lectura que siga haciendo falta (tareas, artefactos) en
   el PVC de ADAM; no volcar secretos a logs.
3. Revocar las claves personales de ClearML del piloto: ClearML web →
   Settings → Personal Access Keys → revoke de la clave usada por
   `Maritornes/.env`.
4. Borrar `~/.config/maritornes/clearml.conf` (`chmod 600` → `shred -u`) y
   vaciar los valores de `CLEARML_*` en `Maritornes/.env` del modo legado; el
   nodo conserva solo identidad mTLS si sigue enrolado.
5. Deshabilitar y retirar la unidad systemd del piloto:
   `systemctl --user disable --now clearml-agent.service` y eliminar
   `~/.config/systemd/user/clearml-agent.service`.
6. Verificar en ClearML que el agente antiguo no aparece como `online/reserved`;
   si aparece, borrarlo en Workers.
7. Registrar el resultado (fecha, nodo, quién) en `docs/inventory.md`; no pegar
   nunca claves.

## Runbook: revocación de nodo

1. `UPDATE node_credentials SET revoked_at = now() WHERE cert_fingerprint = '<huella>';`
2. La siguiente petición del nodo responde 401 (huella revocada); en Cloudflare
   (si aplica) borrar el certificado de la cuenta para cerrar el edge.
3. Si el nodo sigue vivo, el heartbeat deja de aceptarse; no hay claims ni
   leases que liberar. La tarea ClearML abierta se reconcilia por su estado real
   en ClearML y nunca se reencola a ciegas.
