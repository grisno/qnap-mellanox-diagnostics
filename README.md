# QNAP Mellanox Diagnostics

QPKG de diagnóstico para equipos QNAP x86_64. El destino inicial es TS-1685 con QTS 5.2.12.3715 y kernel 5.10.60-qnap.

## Objetivo del laboratorio

Compilar herramientas Mellanox en GitHub Actions, empaquetarlas como QPKG y permitir que el NAS descargue el artefacto con su checksum SHA-256. La descarga no instala el paquete ni modifica firmware.

## Destino conocido

La información del proyecto QNAP identifica el adaptador como ConnectX-4 EN 50GbE dual-port:

- Part number: `MCX414A-GCA_Ax`
- PSID: `MT_2610110035`
- Firmware: `12.28.4706`
- PCI functions: `0a:00.0` y `0a:00.1`
- Arquitectura: `x86_64`
- GNU libc: `2.21`

La identificación de tarjeta procede de la salida de `flint -d 0a:00.0 q full` registrada en el proyecto QNAP. El NAS ya contiene una referencia de MFT 4.31.0-149 en `/share/CACHEDEV1_DATA/Public/mft_4.31.0-149_amd64/data/usr/bin`.

El inventario actual del NAS confirma el kernel y la libc. Su `lspci` de BusyBox no admite `-d`; por ello, el collector usa sysfs para enumerar los dispositivos PCI de Mellanox.

## Alcance inicial

La primera herramienta candidata es `mstflint`, desde el repositorio público de Mellanox. La primera iteración se limitará a consultas de inventario y firmware. No se documentarán ni expondrán comandos de actualización o escritura de firmware.

El binario upstream incluye funciones de escritura. Ocultar esas opciones en un wrapper mejora el flujo de uso, pero no crea una frontera de seguridad para un administrador con acceso al NAS.

## Compatibilidad

La ABI del objetivo ya está identificada como GNU libc 2.21. La compilación deberá usar una toolchain o sysroot compatible con ese nivel; un binario compilado contra una libc más reciente no se aceptará como QNAP-compatible.

El primer artefacto será candidato de laboratorio hasta que se instale en el TS-1685 y se verifiquen las consultas con la tarjeta identificada.

## Flujo previsto

- GitHub Actions compila y empaqueta en cambios de `develop`.
- El workflow manual se integrará en la rama predeterminada antes de que el NAS pueda iniciarlo mediante `workflow_dispatch`.
- El NAS descarga el artefacto de la ejecución concreta y verifica SHA-256.
- La instalación queda separada de la descarga.

Estado actual: `develop` contiene el collector, el empaquetado QPKG y un workflow de GitHub Actions que compila `mstflint` con la toolchain x86 de QNAP y sube el `.qpkg` junto con su SHA-256 como artefacto de la ejecución. El primer build debe completarse y el paquete debe probarse en el TS-1685 antes de considerarlo validado. La rama `main` aún conserva solo el commit semilla; el flujo de trabajo se integrará allí después de revisar el resultado de `develop`.
