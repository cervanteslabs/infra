# Mapa de credenciales (sin secretos)

Ubicaciones, permisos y rotación. Nunca se documenta el valor.

| Credencial | Dónde vive | Permisos | Rotación |
|---|---|---|---|
| Claves ClearML del agente supervisado (`CLEARML_ACCESS_KEY`/`CLEARML_SECRET_KEY`) | Entorno privado al ejecutar `maritornes install`; escritas en `~/.config/maritornes/clearml.conf` (`chmod 600`), nunca en repo ni logs | Agente ClearML del nodo: consume tareas de la cola aprobada y lee artefactos. En OSS sin RBAC por cola, un nodo podría ver tareas ajenas (aislamiento de credenciales pendiente, ADR-0012) | Rotar en ClearML y regenerar `clearml.conf`; retirar credenciales al dar de baja el nodo |
| Claves ClearML del piloto legado (`CLEARML_ACCESS_KEY`/`CLEARML_SECRET_KEY`) | `Maritornes/.env` en el host del nodo (gitignored, modo `provision-gpu-worker.sh`) | Cuenta personal del contribuidor: cola propia del piloto | Rotación previa al retiro del modo piloto (abajo); no coexistir con el agente supervisado |
| Claves admin ClearML (`apiserverKey`/`apiserverSecret`, `secureAuthTokenSecret`, `testUser*`) | `kubernetes/clearml/values-secret.yaml` (gitignored, 600); generadas por `scripts/generate-secrets.sh` | Administración del servidor OSS | Regenerar con `make secrets` + `make deploy` autorizado |
| Password admin UI ClearML | `kubernetes/clearml/.admin-credentials` (gitignored, no versionado) | Acceso web admin | Igual que arriba |
| Token de túnel Cloudflare | Secret K8s del conector + variable/Terraform (fuera de Git) | Crear túneles y servir los hostnames configurados | Rotar en Cloudflare, actualizar Secret, reiniciar conector (runbook `credential-rotation.md`) |
| Access Service Token (`CF-Access-Client-Id`/`Secret`) | Terraform state/secret store; desactivado por defecto | Hostnames con política `non_identity` | `client_secret_version++`, fijar `previous_client_secret_expires_at`, actualizar consumidores, revocar anterior |
| Cloudflare API Token | `infra/.env` (gitignored) / gestor de secretos | Permisos mínimos de zona/account para Terraform | Crear nuevo mínimo, actualizar, revocar viejo |
| `CERVANTESLABS_TOKEN`, `HETZNER_TOKEN` | `~/.config/quijote/cervanteslabs.env` (600) | Llamadas auxiliares de sondeo | No versionar; rotar en origen si se exponen |
| **Credenciales de nodo** | Solo en el host del contribuidor: clave ECDSA P-256 en `~/.local/state/maritornes/identity/` (directorio 0700, clave 0600) | Identidad RFC 9421; `keyid` = huella SHA-256 del SPKI en `node_credentials.key_fingerprint`; sin CA ni certificados cliente | Rotación firmada con `maritornes rotate-key` (`superseded_at`, solape de 7 días); re-enrolamiento si se pierde la clave |
| Revocación de credenciales de nodo | `node_credentials.revoked_at` en PostgreSQL de Ventero | Revocación inmediata en cada petición | No depende de Cloudflare |

## Sin CA interna (ADR-0013)

No hay CA, certificados cliente, `MARITORNES_CA_KEY`/`MARITORNES_CA_CERT` ni
ingress nginx con `ssl_verify_client`. La clave ECDSA P-256 se genera en el nodo
y la identidad se valida mediante RFC 9421 en Ventero. El perfil canónico está
en `eduardez/Ventero/contracts/rfc9421/PROFILE.md`.

## Runbook: rotación previa al retiro del modo piloto

1. Confirmar que el nodo piloto ya no tiene el daemon `clearml-agent` activo
   (`systemctl --user is-active clearml-agent` → inactive).
2. Archivar evidencia de lectura que siga haciendo falta (tareas, artefactos) en
   el PVC del clúster; no volcar secretos a logs.
3. Revocar las claves personales de ClearML del piloto: ClearML web →
   Settings → Personal Access Keys → revoke de la clave usada por
   `Maritornes/.env`.
4. Borrar `~/.config/maritornes/clearml.conf` (`chmod 600` → `shred -u`) y
   vaciar los valores de `CLEARML_*` en `Maritornes/.env` del modo legado; el
   nodo conserva solo su clave RFC 9421 si sigue enrolado.
5. Deshabilitar y retirar la unidad systemd del piloto:
   `systemctl --user disable --now clearml-agent.service` y eliminar
   `~/.config/systemd/user/clearml-agent.service`.
6. Verificar en ClearML que el agente antiguo no aparece como `online/reserved`;
   si aparece, borrarlo en Workers.
7. Registrar el resultado (fecha, nodo, quién) en `docs/inventory.md`; no pegar
   nunca claves.

## Runbook: revocación de nodo

1. En Ventero, revocar la credencial del nodo (`revoked_at` en
   `node_credentials` mediante la acción administrativa o SQL explícito).
2. La siguiente petición firmada responde 403 (`node credential revoked`); no
   hay certificados que borrar en Cloudflare ni CA que rotar.
3. Si el nodo sigue vivo, el heartbeat deja de aceptarse; no hay claims ni
   leases que liberar. La tarea ClearML abierta se reconcilia por su estado real
   en ClearML y nunca se reencola a ciegas.
