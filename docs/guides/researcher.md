# Guía para investigadores

Ingreso al flujo de experimentos de CervantesLabs. El investigador usa Discord y
no entra al dashboard Ventero ni a Ventero; el entorno comunitario de producción
sigue cerrado y el uso actual es el laboratorio DEV autorizado.

## Requisitos

- Cuenta de Discord con rol en la guild CervantesLabs.
- Rol de investigador o administrador en Discord para lanzar; revisores solo
  consultan. El investigador no recibe OAuth2 ni sesión de Ventero.
- Conocimiento del repositorio del proyecto, la rama y el perfil de ejecución
  aprobado.
- Las credenciales ClearML personales no se piden ni se pegan en chats,
  issues o logs. Ventero y Maritornes usan sus propias credenciales.

## Lanzar un experimento

### Desde Discord

1. Entrar a la guild y al canal del proyecto.
2. Comprobar identidad con `/ventero whoami`.
3. Consultar la ayuda con `/ventero help`.
4. Lanzar un PR con `/ventero run pr:<ref>`. Se admite un número, `#12`, `PR12`,
   `owner/repo#12` o URL del mismo repositorio del canal. No se admiten forks,
   issues, otros repositorios ni referencias ambiguas.
5. Si la política bloquea, el mensaje indica el motivo y no se crea ninguna
   tarea. Un run activo duplicado devuelve el hilo existente.

Ventero es el plano de control interno: valida la solicitud y publica el
resultado; no es una interfaz para investigadores. El dashboard Ventero es de
uso administrativo.

## Qué necesita el PR

- Artefacto aprobado para el mismo perfil y versión.
- `build_commit_sha` igual al SHA de cabeza del PR.
- `image_digest` igual al del perfil aprobado.
- PR abierto, no draft, sin fork y en el repositorio base correcto.
- Rol vigente en el momento de admitir y de despachar.

Si falta el artefacto, el run queda en `WAITING_REVIEW` por revisión de build
confiable. No se despacha un run no verificado.

## Seguir el estado

```text
/ventero status run:<id>
/ventero cancel run:<id>
/ventero rerun run:<id>
```

- `status` muestra estado, entrega y motivo de bloqueo.
- `cancel` pide confirmación y espera evidencia del ejecutor.
- `rerun` crea un run nuevo enlazado al anterior y exige confirmación.
- El resultado se publica en el hilo y en el comentario del PR. El run puede
  fallar por red, cuota, política o caída de ClearML; el mensaje conserva la
  causa.

## Límites y seguridad

- No compartir tokens, cookies, claves ni contenido de `clearml.conf`.
- No desactivar Access, MFA ni controles de red.
- El RBAC de investigadores se gestiona en Discord y Ventero; el investigador no
  necesita credenciales ni permisos de ClearML.
- Los datasets y checkpoints grandes no deben atravesar el fileserver NFS ni
  proxies HTTP; usar almacenamiento aprobado S3 compatible. ClearML no es
  público: el acceso es privado por red privada autorizada para operadores y agentes.
- La ejecución comunitaria y la publicación de resultados en producción no están
  abiertas; el laboratorio DEV autorizado es el uso actual.
- Ante un incidente o una credencial expuesta, seguir `SECURITY.md` y el runbook
  de incidentes; no pegar secretos en el reporte.

## Referencias

- [Flujo completo de entrenamiento](../training-flow.md)
- [Comandos de Ventero](https://github.com/eduardez/Ventero/blob/main/docs/discord/comandos.md)
- [Operación y PR runs](https://github.com/eduardez/Ventero/blob/main/docs/discord/github-clearml.md)
- [Seguridad](../security.md)
- [Wiki de CervantesLabs](https://github.com/cervanteslabs/infra/wiki)
