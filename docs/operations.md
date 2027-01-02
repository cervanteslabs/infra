# Operación de CervantesLabs 2.0

Mapa corto de salud, diagnóstico, rollback y respuesta. La infraestructura no
está aplicada; este documento describe los controles preparados y no autoriza
operaciones sobre el clúster K3s, Cloudflare, ClearML ni GitHub.

## Salud

| Componente | Comprobación | Esperado |
|---|---|---|
| Ventero | `GET /api/v1/health/live`, `GET /api/v1/health/ready` | 200; readiness solo con PostgreSQL y dependencias listas |
| Conector `cloudflared-ventero` | `GET http://127.0.0.1:2000/ready` dentro del pod | 200 cuando el túnel está conectado |
| Maritornes | `maritornes doctor --json`; `maritornes status --json` | Driver, Podman rootless, CDI, SELinux, disco y reloj en verde; pausa local visible |
| ClearML | Web/API mediante acceso privado (red privada autorizada o intra-clúster); workers y colas en el dashboard | Tarea en estado real; una cola no prueba ejecución |
| Nodos | Heartbeat e inventario firmados en Ventero | `AVAILABLE` sin revocación; huella `keyid` registrada |
| Outbox | Revisar `run_deliveries` pendientes y fallos | Reintentos con backoff; sin hilos duplicados |

## Síntomas y runbooks

| Síntoma | Primero revisar | Runbook |
|---|---|---|
| Hostname Ventero devuelve 404 | Endpoints deshabilitados, túnel y fallback 404 | [túnel](../runbooks/tunnel-failure.md) |
| Logs del conector sin conexión | Token de túnel, Secret y salida 7844 | [túnel](../runbooks/tunnel-failure.md) |
| ClearML inaccesible desde operador/agente | Red privada/ACL, `port-forward` local, acceso privado autorizado, `kubectl -n clearml get svc` (ClusterIP) | [red](networking.md) |
| Nodo rechazado 401/403 | Firma RFC 9421, `keyid`, nonce, ventana o revocación | [node-auth-rfc9421](../runbooks/node-auth-rfc9421.md) |
| Run atascado en `WAITING_REVIEW` | Artefacto aprobado, SHA, `image_digest`, rol o PR draft | [flujo de entrenamiento](training-flow.md) |
| Tarea no aparece en ClearML | `VENTERO_RUNS_DISPATCH_ENABLED`, configuración y caída de backend | [operación de Ventero](https://github.com/eduardez/Ventero/blob/main/docs/discord/github-clearml.md) |
| Resultado sin publicar | Outbox, permisos de GitHub App, hilo de Discord | [operación de Ventero](https://github.com/eduardez/Ventero/blob/main/docs/discord/github-clearml.md) |
| Sospecha de exposición o credencial filtrada | Contener, rotar, revisar auditoría | [incidentes](../runbooks/incident-response.md) |
| Pérdida de datos o restauración | Backup y prueba de restore | [backup](../runbooks/backup-restore.md) |
| Cambio de host o migración futura | Dominios e identidades estables | [migración](../runbooks/migration-to-vps.md) |

## Diagnóstico de nodo

```bash
maritornes doctor --json
maritornes availability --json
maritornes once
```

- `doctor` no modifica el sistema.
- `availability` muestra pausa, drain, ventana, batería y observación GPU.
- `once` ejecuta un ciclo de heartbeat e inventario firmados.
- Un replay de nonce responde 403; sin firma, 401; digest alterado, 401.

## Rollback y respaldo

- **Ventero**: imagen por digest y `helm rollback cervantes-compute -n ventero`.
- **Maritornes**: `scripts/install-user.sh rollback`; el nodo queda en pausa.
- **Terraform**: state versionado en R2; recuperación en
  [`terraform-backend-r2.md`](terraform-backend-r2.md). No editar el state a
  mano.
- **PostgreSQL**: `pg_dump` programado y restore probado según
  [`runbooks/backup-restore.md`](runbooks/backup-restore.md).
- **ClearML**: seguir el procedimiento vigente del clúster; no copiar directorios
  de datos en caliente. El cambio a ClusterIP/red privada autorizada no altera backups.

## Logs y secretos

- Nunca imprimir tokens, cabeceras de autenticación, contenido de
  `clearml.conf`, claves privadas ni cadenas de conexión.
- Sanear IPs internas, rutas personales, nombres de nodos y UUID de GPU antes de
  compartir logs.
- El escaneo local de secretos es parte de `make validate-local`.

## Herramientas no disponibles

En la máquina de trabajo actual no están instalados `helm`, `kubectl` ni
`tflint`. Los checks ejecutados se limitan a `make validate-local`; las
comprobaciones que requieran esas herramientas deben ejecutarse en una sesión
autorizada y reportarse como pendientes. La ruta `port-forward` + acceso privado
autorizado tampoco se ejecutó en esta fase.
