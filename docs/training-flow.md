# Flujo de entrenamiento de extremo a extremo

Este documento describe el recorrido completo desde la solicitud de un
investigador hasta el resultado publicado. Cada componente mantiene el detalle
en su repositorio; aquí se enlaza la fuente canónica y se explican las
fronteras.

## Componentes

| Componente | Responsabilidad | Fuente canónica |
|---|---|---|
| Discord y Ventero (control) | Comandos, roles, OAuth2 administrativo y tablero interno | [Ventero docs](https://github.com/eduardez/Ventero/tree/main/docs) |
| Ventero | Admisión, procedencia del artefacto, persistencia en PostgreSQL, encolado en ClearML, reconciliación y publicación | [Ventero arquitectura](https://github.com/eduardez/Ventero/blob/main/docs/architecture.md) |
| ClearML OSS | Cola, orden y asignación de tareas; seguimiento de métricas y artefactos | [Infra arquitectura](architecture.md) |
| Maritornes | Enrolamiento del nodo, identidad RFC 9421, consentimiento y supervisión de `clearml-agent` | [Maritornes arquitectura](https://github.com/eduardez/Maritornes/blob/main/docs/architecture.md) |
| Cloudflare | DNS, Access, túnel Ventero y controles de borde; ClearML privado por red privada autorizada | [Infra endpoints](endpoints-matrix.md) y [seguridad](security.md) |

Regla de autoridad: ClearML es el único scheduler y asignador. Ventero valida,
persiste y encola; no elige worker. Maritornes no implementa scheduler ni
ejecutor propio: supervisa `clearml-agent` y aplica política local.

## Recorrido

```mermaid
flowchart LR
  R[Investigador] --> D[Discord]
  D --> V[Ventero: admisión, RBAC y artefacto aprobado]
  V --> Q[PostgreSQL: run, intent y eventos]
  V --> C[ClearML: una tarea en la cola aprobada]
  C --> A[ClearML Agent supervisado por Maritornes]
  A --> G[GPU asignada por UUID]
  G --> M[Métricas, logs y artefactos en ClearML]
  M --> V
  V --> O[Outbox: hilo Discord y comentario GitHub]
  O --> R
```

1. **Entrada.** El investigador lanza `/ventero run pr:<ref>` desde Discord; no
   entra al dashboard Ventero. Discord y el RBAC de Ventero autorizan la
   solicitud; las operaciones administrativas exigen MFA. El canal Discord solo
   acepta el repositorio del proyecto y la guild configurada.
2. **Admisión.** Ventero revalida el rol en vivo, el PR (no draft, sin fork,
   mismo repositorio y SHA de cabeza), la política aprobada y el perfil. Un PR
   sin artefacto aprobado queda en `WAITING_REVIEW` con motivo de revisión de
   build confiable.
3. **Procedencia.** El artefacto aprobado debe existir en `run_artifacts`, con
   `build_commit_sha` igual al SHA de cabeza, `image_digest` igual al del perfil
   y `approved_at` fijado sin `revoked_at`. Cambios de SHA o retirada del rol
   bloquean el run.
4. **Un run activo por PR.** Un run duplicado devuelve el hilo existente; un
   resultado terminal no se reejecuta sin `rerun`. La intención de despacho
   (`run_dispatch_intents`) se persiste antes de crear o encolar la tarea y se
   marca con un `attempt_marker` único.
5. **Despacho.** Con `VENTERO_RUNS_DISPATCH_ENABLED=true`, Ventero crea y
   encola una tarea en la cola del perfil. Un fallo de ClearML o una respuesta
   perdida deja estado `AMBIGUOUS` o error, nunca un `QUEUED` falso. Sin la
   variable activa, el despacho real queda bloqueado.
6. **Nodo y ejecución.** Maritornes mantiene identidad ECDSA P-256 y firma
   cada petición con RFC 9421, `Content-Digest` y nonce de un solo uso. En
   enrolamiento se usa un código single-use, aprobación manual y activación
   firmada. El nodo reporta heartbeat e inventario; la pausa local, el drain, la
   ventana horaria y los límites prevalecen sobre cualquier instrucción remota.
7. **ClearML Agent.** Maritornes instala y supervisa `clearml-agent` 4.0.19 como
   subproceso. El agente consume la cola y ejecuta la tarea; la GPU se selecciona
   por UUID vía CDI. El contenedor gestionado por ClearML conserva limitaciones
   de aislamiento documentadas en el ADR-0012.
8. **Reconciliación.** Ventero consulta el estado real de la tarea y las
   métricas validadas (`readValidatedTaskMetrics`, con fallback estricto al JSON
   `sandbox-smoke-v1`). Los errores de transporte se distinguen de la ausencia
   de evidencia. `finalizeRun` es idempotente y produce un único lote terminal.
9. **Entrega.** La outbox (`run_deliveries`) envía el resultado al hilo de
   Discord y al comentario del PR mediante la GitHub App. Reintentos con
   backoff para errores transitorios; un fallo permanente queda visible como
   fallo del run. El operador puede reencolar solo entregas fallidas con
   `POST /api/v1/discord/runs/{id}/replay`, con MFA y mismo origen.

## Puertas fail-closed

- Sin sesión válida: 401. Sin capability: 403. `X-Discord-User-ID` nunca
  autentica.
- Sin `VENTERO_RUNS_DISPATCH_ENABLED=true`: no hay despacho real.
- Sin tarea creada y confirmada en ClearML: el run no se anuncia como encolado.
- Sin firma RFC 9421 válida, `keyid` registrado, digest correcto y nonce nuevo:
  la petición de nodo se rechaza.
- Pausa local o drain en Maritornes: el agente no arranca.
- ClearML caído: dispatch fail-closed y sin estado `queued`; la reconciliación
  recupera intents sin reencolar a ciegas.
- `VENTERO_DISABLE_SCHEDULER=1`, `DISCORD_INTERACTIONS_ENABLED=false` y
  `DISCORD_SUBMISSIONS_ENABLED=false` permiten apagar por separado.

## Evidencia E2E disponible

La aceptación de laboratorio del 2027-01-02 cubrió 46 checks: 45 PASS-REAL y 1
PASS-SIM por transporte Discord/GitHub simulado. Incluyó enrolamiento y
rotación reales con binario Maritornes, vectores RFC 9421, inventario de una
GPU de laboratorio, una tarea ClearML única, entrenamiento real con 20 pasos,
872 parámetros, `eval_loss=4.7278` y checkpoint, y reconciliación con
resultados en el outbox. Los defectos D-01 y D-08 se corrigieron en los PR #32
y #33 de Ventero. Los datos internos de la sesión no se replican aquí.

Límites abiertos: entrega real a Discord/GitHub no ejecutada en producción,
aislamiento de contenedor ClearML incompleto y multiplicidad de hosts no
probada. El RBAC de investigadores se gestiona en Discord y Ventero.

## Seguir leyendo

- [Guía del investigador](guides/researcher.md)
- [Guía del contribuidor](guides/contributor.md)
- [Guía del administrador](guides/administrator.md)
- [Arquitectura](architecture.md)
- [Manual de despliegue](../DEPLOYMENT.md)
- [ADR-0012](decisions/0012-maritornes-comunidad.md) y [ADR-0013](decisions/0013-node-auth-rfc9421.md)
