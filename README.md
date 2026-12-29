# QNAP Mellanox Diagnostics

QPKG de diagnóstico para equipos QNAP x86_64. El primer destino de laboratorio es TS-1685 con QTS 5.2.12.3715.

El repositorio separa tres etapas:

1. Compilación de las herramientas Mellanox en GitHub Actions.
2. Generación de un QPKG reproducible con QDK y checksum SHA-256.
3. Descarga del artefacto desde el QNAP para instalación y validación local.

La compilación y la descarga no instalarán ni modificarán firmware automáticamente.

## Alcance inicial

La primera herramienta candidata es `mstflint`, desde el repositorio oficial de Mellanox. El paquete se limitará a consultas de inventario y firmware durante la primera validación. Las operaciones de actualización o escritura de firmware quedan fuera del flujo de uso documentado.

La interfaz de consulta no constituye una frontera de seguridad: el binario upstream de `mstflint` incluye funciones de escritura. El paquete debe describirlo claramente y no ofrecer comandos de escritura en sus wrappers.

## Compatibilidad pendiente

La arquitectura del NAS y la versión de QTS están identificadas, pero aún falta fijar la ABI de usuario de la instalación objetivo y el modelo/PSID de la tarjeta. El artefacto no se debe considerar validado para instalación hasta comprobar esas dos propiedades y ejecutar las consultas en el TS-1685.

Para recopilar esos datos, usar:

```sh
sh scripts/collect-qnap-target-info.sh
```

El informe se guarda localmente con permisos restringidos. Revísalo antes de compartirlo.

## Flujo previsto

- El workflow de GitHub Actions se ejecuta en `develop` para compilar y empaquetar cada cambio.
- Tras integrar el workflow en la rama predeterminada, el NAS podrá iniciar una compilación manual y descargar el artefacto de esa ejecución.
- El cliente del NAS verificará SHA-256 y dejará el `.qpkg` preparado para instalar.
- La instalación será una acción separada.

Estado actual: definición inicial del alcance y recopilación de datos del destino. El empaquetado todavía no está validado.
