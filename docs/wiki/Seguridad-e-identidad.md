# Seguridad e identidad

Resumen de controles. La matriz completa y los detalles internos viven en los
documentos canónicos enlazados.

## Identidades

| Identidad | Cómo se autentica | Dónde se autoriza |
|---|---|---|
| Investigador, revisor, administrador | Cuenta y rol en Discord; sin acceso al dashboard Ventero | Discord; Ventero valida y publica internamente |
| Bot Discord | Firma Ed25519 del cuerpo crudo y timestamp | Ventero antes de parsear |
| Nodo Maritornes | Firma RFC 9421 ECDSA P-256, `Content-Digest` y nonce de un solo uso | Ventero: `keyid` por huella SPKI y revocación |
| Automatización CI | Access Service Token | Cloudflare Access con política `non_identity` |
| Conector `cloudflared-ventero` | Token de túnel Ventero en Secret de Kubernetes | Namespace y NetworkPolicy |
| Operador/agente ClearML en red privada | Identidad de dispositivo en la red privada + credenciales ClearML propias | ACL de la red privada y NetworkPolicy ClearML |

## Controles

- Access default deny; sin bypass ni `everyone`.
- `enable_public_access=false` y `enable_ventero_endpoints=false` por defecto; fallback 404 del túnel.
- ClearML privado (ADR-0015): Services ClusterIP, sin DNS/Access/túnel ni NodePort/LoadBalancer.
- `origin_request.access.required=true` en servicios con identidad, validado
  también en el origen.
- Sin CA propia, sin certificados cliente y sin confiar en cabeceras de proxy.
- Ventero valida firma, ventana temporal, digest y nonce atómico en PostgreSQL.
- Secretos fuera de Git y de logs; state Terraform tratado como secreto.
- NetworkPolicies acotadas en el namespace de ClearML (default-deny, allowlist Ventero→apiserver :8008 y acceso privado por red privada autorizada).

## Límites abiertos

- ClearML OSS no aísla credenciales por cola ni por artefacto; por eso ClearML
  es privado (sin exposición pública, ADR-0015) hasta demostrar aislamiento.
- El contenedor gestionado por ClearML conserva red, configuración montada y
  rootfs escribible; riesgo documentado en ADR-0012.
- Los hostnames públicos permanecen deshabilitados por defecto. El RBAC de
  investigadores se gestiona en Discord y Ventero.

## Enlaces canónicos

- [ADR-0012: Maritornes y ClearML](https://github.com/cervanteslabs/infra/blob/main/docs/decisions/0012-maritornes-comunidad.md)
- [ADR-0015: ClearML privado en red privada](https://github.com/cervanteslabs/infra/blob/main/docs/decisions/0015-clearml-privado-red-privada.md)
- [Perfil RFC 9421](https://github.com/eduardez/Ventero/blob/main/contracts/rfc9421/PROFILE.md)
- [Threat model de Ventero](https://github.com/eduardez/Ventero/blob/main/docs/threat-model.md)
