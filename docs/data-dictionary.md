# Windows Bootstrap - Diccionario de datos

**Estado:** Diseño preliminar; los esquemas JSON se crearán tras aprobación.

## 1. Entidades

| Entidad | Identificador | Descripción |
|---|---|---|
| MachineProfile | `machineId` | Política de instalación y restauración para un equipo |
| BackupSnapshot | `backupId` | Captura inmutable de un equipo en una fecha |
| BackupFile | `relativePath` | Archivo dentro del snapshot y su integridad |
| PackageSelection | `packageId` | Paquete y fuente para instalación |
| BackupCatalogEntry | `backupId` | Metadatos no sensibles para descubrir una captura |
| RecoveryRun | `runId` | Estado mutable de una operación de recuperación |

## 2. MachineProfile

| Campo | Tipo | Obligatorio | Regla |
|---|---|---|---|
| `schemaVersion` | string | Sí | Versión del contrato |
| `machineId` | string | Sí | Identificador estable, p. ej. `thinkpad-t490` |
| `displayName` | string | Sí | Nombre legible |
| `hardwareMatch` | object | No | Fabricante/modelo usados solo como sugerencia |
| `packageGroups` | string[] | Sí | Manifiestos compartidos aplicables |
| `extraPackages` | array | No | Paquetes exclusivos del equipo |
| `excludedPackages` | string[] | No | Exclusiones explícitas |
| `configurationSets` | string[] | Sí | Conjuntos que respaldar/restaurar |
| `manualSteps` | string[] | No | Acciones asistidas |

## 3. BackupSnapshot

| Campo | Tipo | Obligatorio | Regla |
|---|---|---|---|
| `schemaVersion` | string | Sí | Contrato de lectura |
| `backupId` | string | Sí | Único e inmutable |
| `machineId` | string | Sí | Debe referir al perfil origen |
| `createdAtUtc` | string | Sí | Fecha ISO 8601 UTC |
| `toolVersion` | string | Sí | Versión de la app |
| `sourceOS` | object | Sí | Información no sensible de Windows |
| `packages` | array | Sí | Selección congelada de instalación |
| `files` | BackupFile[] | Sí | Rutas relativas, tamaños y hashes |
| `manualSteps` | string[] | No | Pasos no automatizados |
| `exclusions` | string[] | No | Datos deliberadamente no incluidos |

## 4. BackupFile

| Campo | Tipo | Obligatorio | Regla |
|---|---|---|---|
| `relativePath` | string | Sí | Sin ruta absoluta ni `..` |
| `sha256` | string | Sí | 64 caracteres hexadecimales |
| `sizeBytes` | integer | Sí | Mayor o igual a cero |
| `logicalTarget` | string | Sí | Identificador de destino permitido, no ruta arbitraria |

## 5. BackupCatalogEntry

`backupId`, `machineId`, `createdAtUtc`, `schemaVersion`, `toolVersion`, `availability` y `integrityStatus`.

El catálogo no contiene nombres de usuario, tokens, claves, rutas privadas absolutas ni contenido de respaldos.

## 6. RecoveryRun

`runId`, `backupId`, `machineId`, `startedAtUtc`, `currentStage`, `stageStatuses`, `pendingReboot`, `lastError`, `updatedAtUtc`.

El estado de ejecución es mutable y se guarda **fuera** del snapshot inmutable.

## 7. Enumeraciones iniciales

- `stageStatuses`: Pending, Running, Completed, Attention, Skipped, Failed, RebootRequired.
- `integrityStatus`: Unknown, Verified, Failed.
- `availability`: Local, SyncedConfirmed, Unavailable, Unknown.

## 8. Reglas de seguridad

- Nunca serializar secretos en el catálogo.
- No usar rutas relativas del ZIP sin validación contra path traversal.
- Validar tamaños y SHA-256 antes de aplicar archivos.
- Los esquemas no sustituyen la validación semántica de permisos, procedencia y destinos.
