# Windows Bootstrap - Diccionario de datos

**Estado:** Contrato de diseño para generar los esquemas JSON; implementación pendiente.

## Entidades

| Entidad | Clave | Responsabilidad |
|---|---|---|
| `MachineProfile` | `machineId` | Política de aplicaciones y configuraciones por equipo |
| `BackupSnapshot` | `backupId` | Captura inmutable |
| `BackupFile` | `relativePath` | Archivo y su integridad |
| `PackageSelection` | `packageId` | Selección congelada de aplicaciones |
| `BackupCatalog` | `catalogVersion` | Índice lógico privado de respaldos |
| `BackupCatalogEntry` | `backupId` | Entrada para descubrir un respaldo |
| `EncryptedCatalogEnvelope` | `envelopeVersion` | Contenedor público cifrado en GitHub |
| `RecoveryRun` | `runId` | Estado mutable de recuperación |

## MachineProfile

- `schemaVersion`: string obligatorio, versión del contrato.
- `machineId`: string obligatorio, identificador estable (`thinkpad-t490`, `thinkcentre`, `steampc`).
- `displayName`: string obligatorio, nombre visible localmente.
- `hardwareMatch`: objeto opcional, sugerencia de identificación, nunca autoridad única.
- `packageGroups`: array de strings obligatorio, grupos existentes de `packages/`.
- `extraPackages`: array opcional, aplicaciones específicas.
- `excludedPackages`: array de strings opcional.
- `configurationSets`: array de strings obligatorio.
- `manualSteps`: array de strings opcional.

## BackupSnapshot (`manifest.json`)

- `schemaVersion`: string obligatorio.
- `backupId`: string obligatorio, único e inmutable.
- `machineId`: string obligatorio.
- `createdAtUtc`: string obligatorio, fecha UTC ISO 8601.
- `toolVersion`: string obligatorio.
- `sourceOS`: objeto obligatorio, metadatos mínimos de Windows.
- `packages`: array obligatorio, selección congelada.
- `files`: array obligatorio de `BackupFile`.
- `manualSteps`: array opcional.
- `exclusions`: array opcional.

## BackupFile

- `relativePath`: string obligatorio; ruta relativa normalizada sin traversal.
- `sha256`: string obligatorio; 64 caracteres hexadecimales.
- `sizeBytes`: entero no negativo obligatorio.
- `logicalTarget`: string obligatorio; destino lógico permitido, nunca ruta absoluta arbitraria.

## BackupCatalog y BackupCatalogEntry

El catálogo lógico privado contiene `catalogVersion` y `entries`. Cada entrada registra `backupId`, `machineId`, `createdAtUtc`, `schemaVersion`, `toolVersion`, `availability` e `integrityStatus`; puede contener una referencia lógica opaca a la ubicación privada, nunca credenciales ni rutas absolutas.

- `availability`: `Local`, `SyncedConfirmed`, `Unavailable`, `Unknown`.
- `integrityStatus`: `Unknown`, `Verified`, `Failed`.
- `SyncedConfirmed` solo se usa con evidencia de sincronización, no por copiar a una carpeta OneDrive.
- No se debe confundir entrada publicada con archivo realmente disponible.

## EncryptedCatalogEnvelope

El archivo remoto público contiene exclusivamente datos necesarios para reconocer el formato y descifrar/verificar el catálogo. Se proponen los campos conceptuales `envelopeVersion`, `cipherSuite`, `kdf`, `salt`, `nonce` y `ciphertext`; la definición de formatos y parámetros queda pendiente del contrato criptográfico. Los nombres de equipos, fechas, IDs y referencias privadas deben estar dentro del contenido cifrado, no como campos visibles del sobre.

La contraseña se consulta manualmente en Dashlane y nunca se serializa. El sobre tampoco contiene tokens de publicación GitHub.

## RecoveryRun

- `runId`, `backupId`, `machineId`, `startedAtUtc`, `updatedAtUtc`.
- `currentStage`, `stageStatuses`, `pendingReboot`, `lastError`.
- Estados: `Pending`, `Running`, `Completed`, `Attention`, `Skipped`, `Failed`, `RebootRequired`.
- Persistir fuera del snapshot inmutable; los mensajes de error no deben contener secretos.

## Reglas transversales

- Versionar y validar cada contrato antes de utilizarlo.
- Rechazar rutas absolutas, `..`, enlaces peligrosos, duplicados y destinos no permitidos en ZIP.
- Comprobar hashes y tamaños antes de aplicar archivos.
- La validación JSON no reemplaza la validación de procedencia, autenticidad y autorización.
- Ninguna información personal identificable ni claves de recuperación en GitHub en claro.
- El catálogo cifrado es descubrimiento; OneDrive DOM conserva los respaldos privados.

Ver `security-and-key-recovery.md` para decisiones y límites criptográficos.
