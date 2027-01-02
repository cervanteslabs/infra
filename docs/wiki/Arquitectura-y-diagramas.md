# Arquitectura y diagramas

Vista pública y de alto nivel. Los diagramas canónicos, con detalles de
namespaces, puertos y NetworkPolicies, están en la documentación versionada.

## Vista de componentes

```mermaid
flowchart TB
  subgraph Usuarios["Usuarios y automatización"]
    RI[Investigador]
    CO[Contribuidor de GPU]
    AD[Administrador]
  end
  subgraph Borde["Cloudflare"]
    CF[Access + DNS + túnel Ventero]
  end
  subgraph Privado["Red privada"]
    TN[Red privada para operadores y agentes]
  end
  subgraph Control["Plano de control"]
    VE[Ventero]
    PG[(PostgreSQL)]
  end
  subgraph Ejecucion["Ejecución"]
    CM[ClearML OSS]
    MA[Maritornes en el nodo]
    AG[ClearML Agent]
    GPU[GPU]
  end
  subgraph Externos["Integraciones"]
    DI[Discord]
    GH[GitHub]
  end
  RI --> DI
  DI --> CF
  AD --> CF
  CF --> VE
  VE --> PG
  VE -->|ClusterIP :8008| CM
  TN -.->|acceso privado| CM
  VE --> DI
  VE --> GH
  CO --> MA
  MA --> GPU
  MA --> AG
  AG --> CM
  AG --> GPU
```

## Decisiones de arquitectura vigentes

- **Clúster K3s temporal**: ClearML OSS corre en un clúster K3s con namespace
  dedicado; Cloudflare es la interfaz pública sólo de Ventero.
- **ClearML privado**: sin hostname, DNS, Access ni túnel; Services ClusterIP y
  acceso por red privada autorizada (operadores/agentes) o intra-clúster (ADR-0015).
- **Terraform solo Cloudflare**: túnel Ventero, DNS, Access, WAF, rate limits y
  reglas de transformación; todo deshabilitado por defecto.
- **Kubernetes/Helm para aplicaciones**: manifiestos de ClearML, conectores y
  chart de Ventero; NetworkPolicies acotadas y PSA donde aplique.
- **ClearML único scheduler**: Ventero encola y reconcilia; Maritornes supervisa
  `clearml-agent`; no hay scheduler propio.
- **Autenticación de nodos RFC 9421**: ECDSA P-256, `Content-Digest`,
  ventana temporal y nonces de un solo uso; sin CA ni certificados cliente.
- **Documentación**: este portal navega; el contenido canónico está en
  `infra/docs` y en los repositorios de componente.

## Enlaces canónicos

- [Resumen de la plataforma](Overview)
- [ADR-0012: Maritornes y ClearML](https://github.com/cervanteslabs/infra/blob/main/docs/decisions/0012-maritornes-comunidad.md)
- [ADR-0015: ClearML privado en red privada](https://github.com/cervanteslabs/infra/blob/main/docs/decisions/0015-clearml-privado-red-privada.md)
- [Documentación de Ventero](https://github.com/eduardez/Ventero/tree/main/docs)
