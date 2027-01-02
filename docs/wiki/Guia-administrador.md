# Guía del administrador

Mapa de responsabilidades y controles de CervantesLabs 2.0. La secuencia
completa está en el manual canónico de despliegue.

## Principios

- Access default deny; sin `everyone` ni bypass. Service Tokens solo
  `non_identity` y desactivados por defecto.
- `enable_public_access=false` y `enable_ventero_endpoints=false` por defecto.
  ClearML es privado (ClusterIP/red privada autorizada, ADR-0015), sin hostname ni túnel.
- Nodos con clave ECDSA P-256 y RFC 9421; sin CA ni certificados cliente.
- Secretos fuera de Git y de logs; nunca en issues, chat ni reportes.
- Terraform solo Cloudflare; Kubernetes/Helm para aplicaciones; un único root
  activo.

## Antes de desplegar

1. Activar Zero Trust en Cloudflare.
2. Rotar el token a mínimo privilegio.
3. Crear backend de estado R2 privado con credenciales dedicadas.
4. Crear secretos de administrador fuera de Git.
5. Completar la aceptación física RFC 9421 con un nodo real.

Estos pasos son operativos de infraestructura; el RBAC de investigadores se
gestiona en Discord y Ventero.

No ejecutar `terraform init/plan/apply`, `helm` ni `kubectl` sin autorización
expresa. La validación segura es `make validate-local`.

## Nodos

- Aprobar solo sesiones de enrolamiento revisadas con el propietario.
- Verificar huella pública, heartbeat e inventario firmados.
- Revocar con `revoked_at`; la siguiente petición recibe 403.
- Retirar credenciales ClearML y registrar la acción.

## Emergencias y rollback

- `VENTERO_DISABLE_SCHEDULER=1`, `DISCORD_INTERACTIONS_ENABLED=false`,
  `DISCORD_SUBMISSIONS_ENABLED=false` y `VENTERO_RUNS_DISPATCH_ENABLED`
  distinto de `true` apagan cada parte.
- Ventero: `helm rollback cervantes-compute -n ventero`.
- Maritornes: `scripts/install-user.sh rollback`.
- Terraform: restaurar versión del state R2 y revisar plan; nunca editar el
  state a mano.
- PostgreSQL: `pg_dump` y restore probado.

## Enlaces canónicos

- [Operación y troubleshooting](Operacion-y-troubleshooting)
- [Despliegue](Despliegue)
- [Seguridad e identidad](Seguridad-e-identidad)
- [Runbooks](https://github.com/cervanteslabs/infra/tree/main/docs/runbooks)
