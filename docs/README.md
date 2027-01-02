# Portal de documentación técnica

CervantesLabs usa este repositorio como centro de documentación técnica. La
documentación canónica vive versionada en `docs/`; la wiki de GitHub es un
portal de navegación y no duplica contratos, tablas, procedimientos ni ADR.

Wiki: <https://github.com/cervanteslabs/infra/wiki>

## Reglas de fuentes

- Un hecho tiene una sola casa: el archivo canónico de `docs/` o el repositorio
  del componente (`eduardez/Ventero`, `eduardez/Maritornes`).
- La wiki enlaza rutas canónicas publicadas con URL de GitHub o páginas
  internas de la propia wiki; no copia cuerpo de documentos ni mantiene
  versiones paralelas.
- Las decisiones de arquitectura se registran en `docs/decisions/` con
  Contexto, Decisión, Alternativas, Consecuencias, Implicaciones operativas y
  Condiciones de revisión.
- Notion es el espacio interno de gestión, investigación y coordinación. Las
  decisiones relevantes se sincronizan allí, pero el contrato técnico se lee
  del repositorio.
- El contenido marcado como **interno** no se enlaza desde la wiki ni se pega
  en reportes públicos: inventario nominal de GPU, mapa de credenciales,
  superficie real de acceso, pendientes internos y pruebas negativas detalladas.

## Mapa de documentación

| Documento | Contenido | Visibilidad |
|---|---|---|
| [`../README.md`](../README.md) | Entrada del repositorio y validación local | Público |
| [`architecture.md`](architecture.md) | Arquitectura activa, aislamiento y límites conocidos | Público |
| [`network-diagram.md`](network-diagram.md) | Diagrama de red privada y túnel Ventero | Público |
| [`networking.md`](networking.md) | Red privada, Services internos y Cloudflare | Público |
| [`endpoints-matrix.md`](endpoints-matrix.md) | Endpoints, identidades y controles por host | Público |
| [`security.md`](security.md) | Principios de Access, secretos y aislamiento | Público |
| [`../DEPLOYMENT.md`](../DEPLOYMENT.md) | Manual canónico de despliegue y bloqueos B1-B5 | Público |
| [`deployment.md`](deployment.md) | Prerrequisitos y permisos del despliegue | Público |
| [`training-flow.md`](training-flow.md) | Flujo completo de entrenamiento y evidencia | Público |
| [`guides/researcher.md`](guides/researcher.md) | Guía para investigadores | Público |
| [`guides/contributor.md`](guides/contributor.md) | Guía para contribuidores de GPU | Público |
| [`guides/administrator.md`](guides/administrator.md) | Guía para administradores | Público |
| [`operations.md`](operations.md) | Operación, salud, rollback y troubleshooting | Público |
| [`backlog.md`](backlog.md) | Evolución futura acordada, sin implementar | Público |
| [`repositories.md`](repositories.md) | Repositorios, responsabilidades y compatibilidad | Público |
| [`wiki-sync.md`](wiki-sync.md) | Evaluación y procedimiento de sincronización de la wiki | Público |
| [`decisions/`](decisions/) | ADR vigentes (0010 a 0015) | Público |
| [`runbooks/`](runbooks/README.md) | Runbooks operativos | Público; algunos detalles internos |
| [`agents.md`](agents.md) | Skills y agentes del repositorio | Público |
| [`inventory.md`](inventory.md) | Inventario de componentes y pendientes | Interno |
| [`pending-decisions.md`](pending-decisions.md) | Bloqueos y decisiones pendientes | Interno |
| [`negative-tests.md`](negative-tests.md) | Pruebas negativas N1-N28b | Interno |
| [`inventory/access-matrix.md`](inventory/access-matrix.md) | Superficie real de acceso | Interno |
| [`inventory/credential-map.md`](inventory/credential-map.md) | Ubicaciones y rotación de credenciales | Interno |
| [`inventory/gpus.md`](inventory/gpus.md) | GPU declaradas por miembros | Interno, datos personales |
| [`helm-changes.md`](helm-changes.md) | Ajustes de Helm/post-renderer | Público |
| [`terraform-backend-r2.md`](terraform-backend-r2.md) | Backend de estado Terraform | Público |

## Wiki

Las páginas portables están en [`wiki/`](wiki/). Cada página tiene una
introducción corta, enlaces canónicos y, cuando aporta, un diagrama de alto
nivel sin direcciones internas, nombres de nodos, UUID de GPU ni credenciales.

Procedimiento y evaluación de sincronización: [`wiki-sync.md`](wiki-sync.md).
Decisión de gobierno documental: [`decisions/0014-documentation-portal-wiki.md`](decisions/0014-documentation-portal-wiki.md).

## Validación

```bash
make validate-local
```

Ejecuta `terraform fmt -check`, escaneo de secretos, validación YAML y contrato
del repositorio. No ejecuta Terraform contra Cloudflare, Helm ni Kubernetes.
