# Despliegue

Esta página resume el orden del despliegue y las comprobaciones locales; el detalle
canónico vive en `DEPLOYMENT.md` del repositorio.

## Estado

Preparado, no aplicado. No hay Terraform aplicado, ni Helm/kubectl ejecutados
contra el clúster, ni cambios en Cloudflare, Discord o GitHub Apps.

## Orden

1. **Cloudflare**: Zero Trust, token de mínimo privilegio, backend R2, Terraform
   con endpoints desactivados y túnel único de Ventero. ClearML es privado.
2. **Kubernetes**: namespaces, ServiceAccounts, conectores, PostgreSQL, Ventero,
   NetworkPolicies y verificaciones de pods.
3. **Ventero**: Helm `cervantes-compute`, migraciones por hook, secretos,
   kill switches y salud.
4. **Maritornes**: release verificada, instalación de usuario, enrolamiento con
   aprobación y aceptación RFC 9421.
5. **Discord**: aplicación, OAuth2, roles, comandos e interacciones Ed25519;
   solo DEV hasta aprobación.
6. **GitHub**: GitHub App de permisos mínimos y comentario de PR.
7. **Apertura gradual**: dashboard, enrolamiento, nodos y Discord. ClearML no
   se abre en Internet: acceso privado por red privada autorizada (ADR-0015).

## Bloqueos de despliegue

B1 Zero Trust deshabilitado; B2 token Cloudflare insuficiente; B3 backend de
estado sin crear; B4 secretos solo disponibles para el administrador; B5
aceptación física de nodo pendiente. Ver el manual para la acción de cada uno.
El RBAC de investigadores se gestiona en Discord y Ventero; no bloquea la
preparación de la infraestructura.

## Validación

```bash
make validate-local
```

Sin providers, red ni credenciales: `terraform fmt -check`, escaneo de
secretos, validación YAML y contrato del repositorio.

## Enlaces canónicos

- [Operación y troubleshooting](Operacion-y-troubleshooting)
- [Guía del administrador](Guia-administrador)
- [Seguridad e identidad](Seguridad-e-identidad)
- [Runbooks](https://github.com/cervanteslabs/infra/tree/main/docs/runbooks)
- [ADR-0012: Maritornes y ClearML](https://github.com/cervanteslabs/infra/blob/main/docs/decisions/0012-maritornes-comunidad.md)
