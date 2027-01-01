# Windows Bootstrap - Diccionario de datos

**Estado:** Contratos JSON Schema 2020-12 creados y probados con casos sintéticos; aplicación y respaldo integral pendientes.

## Entidades

| Entidad | Clave | Responsabilidad |
|---|---|---|
| `MachineProfile` | `machineId` | Valores predeterminados por equipo |
| `BackupSnapshot` | `backupId` | Captura inmutable de la selección efectiva |
| `BackupFile` | `relativePath` | Archivo y su integridad |
| `PackageSelection` | `packageId` | Aplicación congelada en el respaldo |
| `BackupCatalog` | `catalogVersion` | Índice lógico privado |
| `BackupCatalogEntry` | `backupId` | Descubrimiento de respaldo |
| `EncryptedCatalogEnvelope` | `envelopeVersion` | Contenedor cifrado público |
| `RecoveryRun` | `runId` | Estado mutable de recuperación |

## MachineProfile

- `schemaVersion`: string obligatorio.
- `machineId`: identificador estable; primera versión funcional `thinkpad-t490`.
- `displayName`: nombre visible localmente.
- `hardwareMatch`: sugerencia opcional, no autoridad única.
- `packageGroups`: array obligatorio de grupos **predeterminados**, no selección forzada.
- `extraPackages`, `excludedPackages`: ajustes del perfil.
- `configurationSets`: array obligatorio de configuraciones predeterminadas.
- `manualSteps`: pasos opcionales.

ThinkCentre y SteamPC se posponen. La selección interactiva no sobrescribe el perfil.

## BackupSnapshot (`manifest.json`)

Campos obligatorios según `schemas/backup.schema.json`:

- `schemaVersion`: string, actualmente `1.0`.
- `backupId`: identificador único e inmutable.
- `machineId`: identificador de equipo.
- `createdAtUtc`: fecha/hora UTC ISO 8601.
- `toolVersion`: versión del ejecutor.
- `sourceOS`: objeto con `name` obligatorio y `version`, `build` opcionales.
- **`selectedPackageGroups`**: array obligatorio de valores únicos `essential`, `development`, `optional`; selección **efectiva** E/D/O, no defaults. Permite array vacío.
- **`selectedConfigurationSets`**: array obligatorio e independiente, de valores únicos `powershell-profile`, `windows-terminal`, `nerd-fonts`, `ps-colorscripts`, `development-settings`; selección **efectiva** de configuraciones. Permite array vacío.
- `packages`: array obligatorio de objetos con `packageId` y `source` (`version` opcional); paquetes efectivos resultantes.
- `files`: array obligatorio de `BackupFile`.

Opcionales: `manualSteps`, `exclusions`.

**Validación:** PowerShell 7.7.1, 4 casos de esquema y 5 comprobaciones específicas de `selectedConfigurationSets`, Exit Code 0 reportado por usuario, commit `3ecf0e01`. Esto no prueba todavía la creación real de un snapshot. La interfaz deberá comunicar explícitamente selecciones vacías y no inferir configuraciones a partir de categorías.

## BackupFile

- `relativePath`: ruta relativa normalizada, sin traversal.
- `sha256`: 64 caracteres hexadecimales.
- `sizeBytes`: entero no negativo.
- `logicalTarget`: destino lógico permitido, no ruta absoluta arbitraria.

## BackupCatalog y BackupCatalogEntry

Catálogo privado: `catalogVersion`, `entries`. Cada entrada identifica `backupId`, `machineId`, `createdAtUtc`, `schemaVersion`, `toolVersion`, `availability`, `integrityStatus` y, cuando corresponda, referencia lógica opaca; nunca credenciales o rutas absolutas.

- `availability`: `Local`, `SyncedConfirmed`, `Unavailable`, `Unknown`.
- `integrityStatus`: `Unknown`, `Verified`, `Failed`.
- `SyncedConfirmed` requiere evidencia de sincronización; una carpeta local OneDrive no basta.
- La publicación del índice no garantiza disponibilidad del archivo.

## EncryptedCatalogEnvelope

Contenedor remoto público: campos conceptuales `envelopeVersion`, `cipherSuite`, `kdf`, `salt`, `nonce`, `ciphertext`; parámetros y autenticidad pendientes del contrato criptográfico. Identificadores, fechas y referencias privadas van dentro del cifrado. Dashlane custodia manualmente la clave; no serializarla ni publicar tokens GitHub.

## RecoveryRun

- `runId`, `backupId`, `machineId`, `startedAtUtc`, `updatedAtUtc`.
- `currentStage`, `stageStatuses`, `pendingReboot`, `lastError`.
- Estados: `Pending`, `Running`, `Completed`, `Attention`, `Skipped`, `Failed`, `RebootRequired`.
- Persistir fuera del snapshot; no incluir secretos en errores.

## Reglas transversales

- Validar esquema y semántica antes de utilizar un respaldo; JSON Schema no comprueba por sí solo la correspondencia entre grupos, configuraciones, paquetes y archivos.
- Rechazar rutas absolutas, `..`, enlaces peligrosos, duplicados y destinos no permitidos en ZIP.
- Verificar hashes y tamaños antes de restaurar; integridad no demuestra autenticidad ni autorización.
- Sin PII ni claves en claro en GitHub.
- GitHub contiene descubrimiento cifrado; OneDrive DOM conserva respaldos privados.

Ver `security-and-key-recovery.md` y `backup-format.md`.
