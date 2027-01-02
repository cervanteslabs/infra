# Índice de ADR

Decisiones de arquitectura vigentes en `cervanteslabs/infra`. Cada ADR tiene
Contexto, Decisión, Alternativas, Consecuencias, Implicaciones operativas y
Condiciones de revisión. Las decisiones históricas archivadas no se listan como
activas.

| ADR | Decisión | Estado |
|---|---|---|
| [0010](https://github.com/cervanteslabs/infra/blob/main/docs/decisions/0010-cluster-temporal-cloudflare.md) | Clúster K3s temporal, Cloudflare estable y archivo de OVH/Hetzner | Aceptada 2026-12-30 |
| 0011 | Provider `cloudflare/cloudflare ~> 5.30.0` y políticas Access reutilizables | Aceptada 2026-12-30 |
| [0012](https://github.com/cervanteslabs/infra/blob/main/docs/decisions/0012-maritornes-comunidad.md) | Maritornes para cómputo comunitario; ClearML único scheduler | Revisada 2027-01-01 |
| 0013 | Autenticación de nodos RFC 9421 + ECDSA P-256; sustituye mTLS | Aprobada 2027-01-02 |
| 0014 | Centro de documentación: repo canónico y wiki de navegación | Aceptada 2027-01-02 |
| [0015](https://github.com/cervanteslabs/infra/blob/main/docs/decisions/0015-clearml-privado-red-privada.md) | ClearML privado por red privada; sin exposición pública | Aceptada 2027-01-02 |

## Notas

- ADR-0013 sustituye la parte de mTLS de ADR-0012, no la decisión de scheduler.
- El texto histórico de mTLS en ADR-0012 se conserva sin cambios.
- Las decisiones de implementación de Ventero viven en
  [`eduardez/Ventero/docs/decisions`](https://github.com/eduardez/Ventero/tree/main/docs/decisions).
- ADR-0014 no autoriza cambios de infraestructura ni workflows nuevos.
