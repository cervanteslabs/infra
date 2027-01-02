# 0012 — Maritornes para cómputo comunitario (ADR-001)

## Estado

Revisada el 2027-01-01. Sustituye la decisión de asignación del 2026-12-31.
No autoriza abrir producción ni incorporar contribuidores.

## Contexto

La versión anterior limitaba ClearML al tracking. Ventero reservaba un worker
antes del encolado y ofrecía trabajos por `claim` y `lease`. Maritornes
arrancaba contenedores directamente. Dos autoridades podían asignar la misma
GPU y discrepar tras perder una respuesta.

## Decisión

- **ClearML** gestiona colas, orden y asignación a agentes. Una cola no es
  evidencia de que un dispositivo haya ejecutado la tarea.
- **Ventero** valida solicitud, rol, PR, SHA y artefacto aprobado. Conserva en
  PostgreSQL la admisión, intención, identificador de tarea y entregas. Encola
  en la cola del perfil validado sin elegir worker. Consulta el estado de la
  tarea y publica el resultado en GitHub y Discord. Si pierde la confirmación,
  debe reconciliar antes de repetir una operación con efectos externos.
- **Maritornes** instala y configura una versión fija de ClearML Agent y lo
  supervisa como subproceso. El consentimiento es local y revocable. El nodo
  controla horarios, límites y exclusividad por UUID, y no acepta trabajo si
  no puede aplicar el aislamiento. El agente de ClearML ejecuta el trabajo.

## Alternativas descartadas

No se mantienen un scheduler de Ventero ni un ejecutor Rust de respaldo.
El canal mTLS de identidad e inventario no concede trabajo. Si ClearML falla,
Ventero no anuncia un encolado sin confirmar y Maritornes no ejecuta por su cuenta.

## Implementación verificada (2027-01-02)

- Ventero `main` `0392114`: valida y encola en la cola del perfil, persiste la
  intención de despacho y reconcilia tareas sin elegir worker. CI verde.
- Maritornes `main` `2ba44a2`: supervisa `clearml-agent==4.0.19`, consentimiento
  local, inventario/heartbeat mTLS y limpieza por label; sin scheduler ni
  ejecutor Rust. CI verde.
- Prueba física aislada (nodo GPU de laboratorio, ClearML real): V-1187 y V-1188,
  una tarea ClearML por intento, CUDA por UUID y resultado en GitHub/Ventero.
- **Riesgos abiertos**: el contenedor gestionado por ClearML conserva red,
  `clearml.conf` montado y rootfs escribible (solo el control CUDA directo se
  validó con `--network=none --read-only`); ClearML OSS no aísla credenciales
  ni artefactos entre colas. El RBAC de investigadores se gestiona en Discord y
  Ventero; este riesgo es de aislamiento técnico de ClearML. El alcance sigue
  siendo laboratorio aislado hasta validar ese aislamiento.
- Trazabilidad: [Ventero #3](https://github.com/eduardez/Ventero/issues/3),
  [Ventero #4](https://github.com/eduardez/Ventero/issues/4),
  [Maritornes #8](https://github.com/eduardez/Maritornes/issues/8),
  [Maritornes #9](https://github.com/eduardez/Maritornes/issues/9).
## mTLS de nodos: cabeceras verificadas y contingencia

Validado en la documentación pública de Cloudflare
(`ssl/client-certificates/forward-a-client-certificate/`,
`ssl/client-certificates/byo-ca/`, `ruleset-engine` fields
`cf.tls_client_auth.*`). Fecha de verificación: 2026-12-31.

### Camino primario — Cloudflare mTLS

Cloudflare expone en Ruleset Engine el resultado de la validación del
certificado cliente (`cf.tls_client_auth.cert_verified`,
`cf.tls_client_auth.cert_revoked`, `cf.tls_client_auth.cert_rfc9440`,
`cf.tls_client_auth.cert_chain_rfc9440`). Las transformaciones de cabecera
*Remove* + *Set dynamic* (en ese orden, las *Remove* sin condición) construyen:

- `Client-Cert` (RFC 9440) solo si
  `cf.tls_client_auth.cert_verified and not cf.tls_client_auth.cert_revoked
  and not cf.tls_client_auth.cert_rfc9440_too_large`.
- `Client-Cert-Chain` solo si además la cadena no está vacía y no excede
  16 KiB.

Cabeceras de forwarding *legacy* (cuenta con Cloudflare Access,
`client_certificate_forwarding=true` por hostname): `Cf-Client-Cert-Der-Base64`
y `Cf-Client-Cert-Sha256`, enviadas solo en la primera petición de la conexión
mTLS; no fiables para validación por petición.

**Regla de Ventero**: el origin que sirve `nodes.<dominio>` **no** confía por sí
solo en esas cabeceras. Además de exigir `Client-Cert`:

1. La cabecera solo llega desde el conector `cloudflared` (regla *Remove*
   incondicional de `Client-Cert` y `Client-Cert-Chain` en el edge y en el
   origin si hubiera ingress intermedio).
2. Ventero deriva la huella SHA-256 del DER recibido y la contrasta con
   `node_credentials.cert_fingerprint` (no revocada, no expirada). Una cabecera
   forjada solo sirve si el cliente pudo presentar un certificado válido.
3. Revocación en Ventero (`node_credentials.revoked_at`) no depende de
   Cloudflare: se evalúa en cada petición.

### Restricción detectada

Subir una CA propia a Cloudflare (BYOCA) requiere cuenta **Enterprise** (máximo
5 CA). La CA gestionada por Cloudflare se emite por API y no autentica contra la
CA interna de Ventero.

### Contingencia activada

Si la cuenta de CervantesLabs no es Enterprise (BYOCA no disponible), se
termina mTLS en el propio origin: ingress nginx dedicado en el clúster K3s con
`ssl_client_certificate /etc/nginx/node-ca/ca.crt`
(`ssl_verify_client on`, TLS extremo a extremo) y el mismo middleware de Ventero
(`requireNodeCert`: huella + revocación). El contrato de aplicación no cambia:
misma cabecera `Client-Cert`, misma tabla `node_credentials`, mismo runbook.

## Consecuencias

- Manifiestos (Helm chart `cervantes-compute`, Ingress/Route del host `nodes.`,
  reglas WAF/transform y ingress nginx de contingencia) se entregan como
  artefactos del repositorio; **no se aplican** sin autorización expresa.
- El daemon del piloto (`provision-gpu-worker.sh`) y el agente hijo de
  Maritornes no pueden coexistir en la misma GPU. La reversión empieza por
  cerrar admisiones, reconciliar tareas y detener el hijo antes de cambiar de versión.

## Implicaciones operativas

ClearML Agent sondea la cola sin una oferta previa de Ventero. Una cola por sí
sola no restringe credenciales. ClearML OSS 2.0 no ofrece las garantías de RBAC
por cola del producto Enterprise. No distribuir credenciales comunes ni
exponerlas al código de una PR. Para ejecutar en nodos no confiables se debe
demostrar que un nodo no puede acceder a otras tareas o artefactos, que solo
entran imágenes revisadas por digest y que los límites y la retirada del
consentimiento se respetan incluso sin conexión. Hasta entonces, solo
laboratorio aislado.

## Condiciones de revisión

Exigir una PR real, un único intento en ClearML, el UUID observado dentro del
contenedor, CUDA, parada y recuperación sin duplicados y resultado visible en
Ventero. Verificar por separado las entregas. Una ejecución directa en Podman
no acredita el recorrido. Seguimiento: [Ventero #4](https://github.com/eduardez/Ventero/issues/4)
y [Maritornes #11](https://github.com/eduardez/Maritornes/issues/11).
