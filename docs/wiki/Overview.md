# Resumen de la plataforma

CervantesLabs reúne infraestructura, plano de control y un agente de nodo para
ejecutar experimentos de ML en GPUs aportadas por miembros. El objetivo es que
un investigador pida un run con trazabilidad, que la identidad y los permisos se
gestionen de forma central y que cada contribuyente controle su máquina.

## Piezas

- **Cloudflare**: borde, DNS, Access y túnel único de Ventero. Los hostnames
  están deshabilitados por defecto. ClearML no tiene exposición pública.
- **ClearML OSS**: cola, scheduler, métricas, artefactos y dashboard de
  experimentos. Corre en un clúster K3s temporal mientras se define el destino
  estable; sus servicios son privados (ClusterIP y red privada autorizada).
- **Ventero**: plano de control en SvelteKit/TypeScript con PostgreSQL. Admite
  runs, valida la procedencia del artefacto, encola en ClearML, reconcilia y
  publica resultados mediante una outbox.
- **Maritornes**: agente Rust del nodo contribuidor. Genera y protege la clave
  ECDSA P-256, firma peticiones RFC 9421 con Ventero y supervisa la instancia de
  `clearml-agent` según la disponibilidad y pausa local.
- **Discord y GitHub**: entrada de comandos y notificaciones; la GitHub App
  publica el comentario del PR. Ninguna operación privilegiada confía en
  cabeceras de identidad sin verificación.

## Flujo resumido

1. El investigador abre un PR y lanza `/ventero run pr:<ref>` desde Discord.
2. Ventero revalida rol, PR, SHA y artefacto aprobado; registra la intención en
   PostgreSQL y encola una única tarea en ClearML.
3. ClearML asigna la tarea a un agente. Maritornes mantiene el agente local
   bajo consentimiento y política de disponibilidad.
4. ClearML ejecuta en la GPU y guarda métricas y artefactos.
5. Ventero reconcilia el estado, valida las métricas y drena la outbox hacia el
   hilo de Discord y el comentario del PR.

## Reglas que no se negocian

- PostgreSQL es la fuente de verdad de Ventero; ClearML es el backend de
  ejecución, no la fuente de verdad.
- ClearML es el único scheduler y asignador; ni Ventero ni Maritornes eligen
  worker.
- Fail-closed: un fallo de ClearML, Discord o GitHub no se convierte en éxito.
- La pausa local del contribuidor prevalece sobre cualquier instrucción remota.
- La identidad de nodo es la firma RFC 9421 con ECDSA P-256, no una cabecera de
  proxy ni un certificado cliente.

## Enlaces canónicos

- [Arquitectura y diagramas](Arquitectura-y-diagramas)
- [Arquitectura de Ventero](https://github.com/eduardez/Ventero/blob/main/docs/architecture.md)
- [Arquitectura de Maritornes](https://github.com/eduardez/Maritornes/blob/main/docs/architecture.md)
- [Seguridad e identidad](Seguridad-e-identidad)
- [Repositorios y compatibilidad](Repositorios-responsabilidades-compatibilidad)
