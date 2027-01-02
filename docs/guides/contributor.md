# Guía para contribuidores de GPU

Alta de un nodo comunitario con Maritornes. El nodo aporta GPU y ejecuta
`clearml-agent` bajo supervisión local; no ejecuta un scheduler ni un ejecutor
propio.

## Requisitos del nodo

- GPU NVIDIA con driver y NVML operativos.
- Podman rootless y CDI configurados.
- Rocky Linux o RHEL 9 como sistema probado; SELinux permisivo solo donde el
  instalador lo documente.
- Espacio y reloj sincronizado; batería observable si el nodo es portátil.
- Un código de enrolamiento emitido por un administrador de Ventero.

No instalar este modo junto al daemon heredado `provision-gpu-worker.sh` en la
misma GPU. Tampoco iniciar un servicio ClearML Agent independiente.

## Instalación

1. Descargar la release `maritornes-<tag>-<target>.tar.gz` desde GitHub
   Releases de `eduardez/Maritornes`.
2. Verificar el archivo con `sha256sum -c SHA256SUMS` y la procedencia de la
   release.
3. Instalar el binario con `scripts/install-user.sh` usando el SHA-256
   verificado. La unidad systemd de usuario queda detenida y el nodo en pausa
   local.
4. Para actualizar, repetir la instalación con el binario y digest nuevos. Para
   volver atrás, `install-user.sh rollback`. No hay auto-actualización.

Detalle de releases: [Maritornes `docs/releases.md`](https://github.com/eduardez/Maritornes/blob/main/docs/releases.md).

## Enrolamiento

```bash
maritornes enroll --code <CODE>
maritornes enroll --wait 600
maritornes doctor
```

1. El comando genera una clave ECDSA P-256 local en
   `~/.local/state/maritornes/` (directorio 0700, clave 0600) y envía
   `POST /api/v1/enroll/start`.
2. Un administrador aprueba la sesión en el dashboard
   (`enroll/sessions/[code]/approve`).
3. El nodo firma y envía `POST /api/v1/enroll/activate` con la clave pública.
   Ventero comprueba la prueba de posesión, la huella y consume el código.
4. El nodo queda disponible tras `doctor`, `install` y `resume`.

La clave privada nunca sale del nodo. El `keyid` es la huella SHA-256 del SPKI y
se registra en Ventero. Perfil de firma canónico:
[Ventero `contracts/rfc9421/PROFILE.md`](https://github.com/eduardez/Ventero/blob/main/contracts/rfc9421/PROFILE.md).

## Configurar ClearML

Crear `~/.config/maritornes/config.toml` con el bloque `[clearml]` revisado:
URL privada de ClearML en la red privada autorizada (ADR-0015), nombre de nodo, cola, UUID de
GPU, versión de agente `4.0.19`, imagen fijada por digest y límites de memoria,
CPU y PIDs. La pausa local y el drain prevalecen sobre Ventero. El agente
conecta directamente a ClearML, no a Ventero; requiere acceso aprobado a la red
privada (o mecanismo privado aprobado) y nunca usa NodePort ni túnel público.

Pasar las credenciales ClearML del nodo por entorno al ejecutar `install`:

```bash
export CLEARML_ACCESS_KEY='...'
export CLEARML_SECRET_KEY='...'
maritornes install --json
```

`install` crea el virtualenv fijado y `clearml.conf` con modo 0600. No pegar
valores en issues, chat, logs ni Git.

## Operación diaria

```bash
maritornes status --json
maritornes availability --json
maritornes pause
maritornes resume
maritornes drain
maritornes drain --undo
maritornes stop --now
maritornes doctor --json
```

- `pause` detiene el agente y prevalece siempre.
- `drain` deja de aceptar trabajo; `drain --undo` lo revoca.
- `resume` solo quita la pausa local; la política sigue decidiendo si el agente
  arranca.
- `stop --now` detiene el subproceso a la fuerza y deja pausa local.
- El heartbeat e inventario se firman con RFC 9421; el inventario tiene
  revisión monotónica.

Rotación de clave:

```bash
maritornes rotate-key
```

Ventero liga la nueva clave al mismo nodo y marca la anterior como
`superseded_at` con solape de 7 días. Revocar una credencial en Ventero basta
para rechazar la siguiente petición; no hay CA ni certificados cliente.

## Baja y seguridad

- `scripts/install-user.sh uninstall` retira la unidad y conserva datos y
  credenciales.
- Detener antes el servicio y ejecutar `maritornes uninstall --confirm` para
  eliminar estado e identidad por separado.
- No reutilizar claves, no copiar `clearml.conf` a otro host y no exponer el
  socket local de control.
- Reportar una credencial expuesta según `SECURITY.md`; no incluirla en el
  reporte.
- La aceptación física de un nodo real sigue pendiente de autorización. No
  asumir que el nodo entra en producción por completar el enrolamiento.

## Referencias

- [Maritornes arquitectura](https://github.com/eduardez/Maritornes/blob/main/docs/architecture.md)
- [Maritornes límites](https://github.com/eduardez/Maritornes/blob/main/docs/limitations.md)
- [Runbook RFC 9421](../runbooks/node-auth-rfc9421.md)
- [Manual de despliegue](../../DEPLOYMENT.md)
- [Wiki de CervantesLabs](https://github.com/cervanteslabs/infra/wiki)
