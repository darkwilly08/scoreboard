# AGENTS.md

Guía operativa para agentes que trabajen en este repositorio (`scoreboard` / `anotador`).

## Toolchain y FVM

- **Siempre** ejecutar Flutter y Dart a través de `fvm` (`fvm flutter ...`, `fvm dart ...`). No usar `flutter` o `dart` globales del sistema.
- La versión de Flutter del proyecto está configurada para FVM (`.fvm/fvm_config.json`, o mediante `fvm use <version>` si se migra a `.fvmrc`).
- Comandos principales:
  - Instalar dependencias: `fvm flutter pub get`
  - Regenerar traducciones (`.arb`): `sh scripts/l10n_generate.sh`
  - Linter / análisis estático: `sh scripts/linter.sh`
  - Tests automatizados: `fvm flutter test`

## Verificación en Emulador

- Para cualquier cambio de UI, navegación, estado o base de datos, **no basta** con correr `flutter test` y `dart analyze`.
- Se debe compilar y ejecutar la aplicación en un emulador corriendo antes de dar por finalizada la tarea:
  1. Listar dispositivos/emuladores disponibles: `fvm flutter devices` (o lanzar uno con `fvm flutter emulators --launch <emulator_id>`).
  2. Ejecutar la app en el emulador de teléfono: `fvm flutter run -d <device_id>`.
  3. Verificar que la app compila, instala, inicia sin errores en consola/logcat y probar los flujos modificados.
