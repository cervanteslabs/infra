# Guía para administradores

Responsabilidades de operación de CervantesLabs 2.0. La secuencia de despliegue
completa y los bloqueos vigentes están en [`../../DEPLOYMENT.md`](../../DEPLOYMENT.md);
esta guía es el mapa de decisiones y controles.

## Principios de administración

- Access en modo default deny, sin `everyone` ni bypass. Service Tokens solo en
  políticas `non_identity` y desactivados por defecto.
- `enable_public_access=false` y `enable_ventero_endpoints=false` por defecto.
  No abrir un host sin Access o sin autenticación propia verificada. ClearML es
  privado (ClusterIP/red privada autorizada, ADR-0015), sin hostname ni túnel.
- TLS de servidor siempre validado. Nodos con clave ECDSA P-256 y RFC 9421;
  sin CA propia, sin certificados cliente y sin cabeceras de proxy como
  identidad.
- Secretos fuera de Git y de logs. `values-secret.yaml`, `.admin-credentials`,
  `.env`, `params.env`, `terraform.tfvars`, `backend.hcl`, `secrets/` y claves
  de nodo nunca se versionan.
- Terraform solo gestiona Cloudflare; Kubernetes y Helm gestionan aplicaciones.
  Un solo root activo: `terraform/environments/prod/`.

## Antes de desplegar

Resolver los bloqueos B1-B5 del manual canónico:

1. Activar Zero Trust en el dashboard de Cloudflare.
2. Rotar el token de Cloudflare por uno de mínimo privilegio.
3. Crear el backend de estado R2 privado con credenciales dedicadas.
4. Crear secretos de administrador fuera de Git.
5. Ejecutar la aceptación física RFC 9421 con un nodo real.

Estos pasos son operativos de infraestructura; el RBAC de investigadores se
gestiona en Discord y Ventero.

No ejecutar `terraform init/plan/apply`, `helm`, `kubectl` ni cambios en
Cloudflare sin autorización expresa del responsable. La validación local segura
es `make validate-local`.

## Secuencia y responsabilidades

| Fase | Acción | Documento |
|---|---|---|
| Cloudflare | Zero Trust, token mínimo, backend R2, Terraform con endpoints OFF | [`DEPLOYMENT.md`](../../DEPLOYMENT.md) §1 |
| K3s | Namespaces, conectores, Postgres, Ventero, NetworkPolicies | [`DEPLOYMENT.md`](../../DEPLOYMENT.md) §2-3 |
| Nodos | Aprobar enrolamiento, verificar heartbeat, rotar y revocar claves | [`guides/contributor.md`](contributor.md), [runbook](../runbooks/node-auth-rfc9421.md) |
| Discord | OAuth2, roles, comandos y interacciones firmadas | [`DEPLOYMENT.md`](../../DEPLOYMENT.md) §5 |
| GitHub | GitHub App mínima, PR y comentario | [`DEPLOYMENT.md`](../../DEPLOYMENT.md) §6 |
| Operación | Salud, backups, rollback, incidentes | [`operations.md`](../operations.md) |

## Aprobación y revocación de nodos

- Aprobar solo sesiones de enrolamiento emitidas por un administrador y
  revisadas por el propietario del nodo.
- Verificar que la huella registrada coincide con la clave pública y que el
  nodo completa heartbeat e inventario firmados.
- Revocar en Ventero (`revoked_at`) ante pérdida, robo o baja. La siguiente
  petición recibe 403; no hay que borrar certificados de Cloudflare.
- Retirar también credenciales ClearML del nodo y registrar la acción.

## Controles de emergencia

- `VENTERO_DISABLE_SCHEDULER=1`: detiene el runtime de reconciliación.
- `DISCORD_INTERACTIONS_ENABLED=false`: apaga interacciones firmadas.
- `DISCORD_SUBMISSIONS_ENABLED=false`: apaga sumisiones.
- `VENTERO_RUNS_DISPATCH_ENABLED` distinto de `true`: bloquea despacho real.
- Rollback de Ventero: `helm rollback cervantes-compute -n ventero`.
- Rollback de Maritornes: `install-user.sh rollback`.
- Rollback de Terraform: restaurar versión de estado R2 y aplicar plan
  revisado; no editar el state a mano.

## Seguridad y respuesta

- Diagnóstico de túnel: [runbook de túnel](../runbooks/tunnel-failure.md).
- Sospecha de exposición: [runbook de incidentes](../runbooks/incident-response.md).
- Rotación de tokens: [runbook de credenciales](../runbooks/credential-rotation.md).
- Backup y restore: [runbook de backup](../runbooks/backup-restore.md).
- Pruebas negativas y límites: `docs/negative-tests.md` y
  `docs/pending-decisions.md` (uso interno).

## Referencias

- [Manual de despliegue](../../DEPLOYMENT.md)
- [Seguridad](../security.md)
- [Arquitectura](../architecture.md)
- [Repositorios y compatibilidad](../repositories.md)
- [Operación](../operations.md)
- [Wiki de CervantesLabs](https://github.com/cervanteslabs/infra/wiki)
