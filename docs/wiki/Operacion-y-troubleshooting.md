# Operación y troubleshooting

Mapa de diagnóstico y respuesta. La infraestructura no está aplicada; este
documento no autoriza operaciones sobre producción.

## Salud

| Componente | Comprobación |
|---|---|
| Ventero | `GET /api/v1/health/live` y `/api/v1/health/ready` |
| Conector `cloudflared-ventero` | `GET http://127.0.0.1:2000/ready` dentro del pod |
| Maritornes | `maritornes doctor --json` y `maritornes status --json` |
| ClearML | Dashboard, tareas y workers mediante acceso privado (red privada autorizada o intra-clúster) |
| Nodos | Heartbeat e inventario firmados en Ventero |

## Síntomas

| Síntoma | Revisar | Runbook |
|---|---|---|
| Hostname Ventero devuelve 404 | Endpoints deshabilitados, túnel y fallback | [Despliegue](Despliegue) |
| ClearML inaccesible desde operador/agente | Red privada, port-forward local, acceso privado autorizado o Service ClusterIP | [Seguridad e identidad](Seguridad-e-identidad) |
| Nodo rechazado 401/403 | Firma, `keyid`, nonce, ventana o revocación | [Seguridad e identidad](Seguridad-e-identidad) |
| Run en `WAITING_REVIEW` | Artefacto, SHA, digest, rol o PR draft | [Flujo de entrenamiento](Flujo-de-entrenamiento) |
| Tarea no aparece en ClearML | `VENTERO_RUNS_DISPATCH_ENABLED`, configuración o caída | [Operación de Ventero](https://github.com/eduardez/Ventero/blob/main/docs/discord/github-clearml.md) |
| Resultado sin publicar | Outbox, GitHub App o hilo de Discord | [Operación de Ventero](https://github.com/eduardez/Ventero/blob/main/docs/discord/github-clearml.md) |
| Posible exposición | Contener, rotar y auditar | [Seguridad e identidad](Seguridad-e-identidad) |
| Restauración | Backup y prueba de restore | [Guía del administrador](Guia-administrador) |

## Rollback

- Ventero: `helm rollback cervantes-compute -n ventero`.
- Maritornes: `scripts/install-user.sh rollback`.
- Terraform: restaurar versión R2 y aplicar plan revisado.
- PostgreSQL: `pg_dump` programado y restore probado.

## Enlaces canónicos

- [Runbooks](https://github.com/cervanteslabs/infra/tree/main/docs/runbooks)
- [Ventero deployment guide](https://github.com/eduardez/Ventero/blob/main/docs/deployment-guide.md)
- [Flujo de entrenamiento](Flujo-de-entrenamiento)
