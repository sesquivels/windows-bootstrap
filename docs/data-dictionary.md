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
- `packageGroups`: array obligatorio de grupos **predeterminados**, no una selección forzada.
- `extraPackages`, `excludedPackages`: ajustes del perfil.
- `configurationSets`: array obligatorio de configuraciones predeterminadas.
- `manualSteps`: pasos opcionales.

ThinkCentre y SteamPC se posponen. La selección interactiva de una operación no sobrescribe el perfil.

## BackupSnapshot (`manifest.json`)

Campos obligatorios según `schemas/backup.schema.json`:

- `schemaVersion`: string, actualmente `1.0`.
- `backupId`: identificador único e inmutable.
- `machineId`: identificador de equipo.
- `createdAtUtc`: fecha/hora UTC ISO 8601.
- `toolVersion`: versión del ejecutor.
- `sourceOS`: objeto con `name` obligatorio y `version`, `build` opcionales.
- **`selectedPackageGroups`**: array obligatorio de valores únicos de `essential`, `development`, `optional`; registra la selección **efectiva** E/D/O confirmada para este snapshot, no los defaults del perfil. El esquema actual permite array vacío; la interfaz deberá tratar explícitamente ese caso.
- `packages`: array obligatorio de objetos con `packageId` y `source` (y `version` opcional); registra los paquetes efectivos resultantes, no solo sus categorías.
- `files`: array obligatorio de `BackupFile`.

Campos opcionales actuales: `manualSteps`, `exclusions`.

**Configuraciones efectivas:** el usuario seleccionará `configurationSets` de forma independiente de E/D/O. El esquema `backup.schema.json` **todavía no contiene** `selectedConfigurationSets` y rechaza campos desconocidos (`additionalProperties: false`). Por tanto, no debe afirmarse que el manifiesto ya conserva esa selección. Antes de implementar el respaldo de configuraciones, se deberá acordar y validar una extensión del contrato, con pruebas positivas y negativas; mientras tanto, el selector E/D/O no debe modificar ni inferir esa selección.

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

- Validar esquema y semántica antes de utilizar un respaldo; el JSON Schema no comprueba por sí solo la correspondencia entre grupos y paquetes.
- Rechazar rutas absolutas, `..`, enlaces peligrosos, duplicados y destinos no permitidos en ZIP.
- Verificar hashes y tamaños antes de restaurar; integridad no demuestra autenticidad ni autorización.
- Sin información personal identificable ni claves en claro en GitHub.
- GitHub contiene descubrimiento cifrado; OneDrive DOM conserva respaldos privados.

Ver `security-and-key-recovery.md` y `backup-format.md`.
