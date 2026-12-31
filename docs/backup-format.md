# Windows Bootstrap - Formato de respaldo

**Estado:** Contrato de diseño; snapshots universales y restauración integral todavía no implementados.

## Almacenamiento

Raíz habitual: `C:\mnt\oneDrive\DOM\Backups\WindowsBootstrap`.

Organización lógica: `machines/{machineId}/{backupId}/`, con `manifest.json`, `files/` y `logs/` opcional sin secretos. El catálogo local se mantiene separado. No mover respaldos históricos en `C:\mnt\oneDrive\DOM\Backups\PowerShellProfile`.

`C:\mnt` no es requisito de recuperación: después de formatear se elegirá la ubicación real de OneDrive.

## Selección efectiva y manifiesto

- `machines/thinkpad-t490.json` define **defaults** E+D+O. La interfaz permite alternar `E`, `D`, `O`, confirmar con Enter o cancelar con Esc.
- La selección confirmada afecta **solo a la operación actual** y no reescribe el perfil.
- Todo snapshot nuevo debe contener `selectedPackageGroups`, array obligatorio de valores únicos `essential`, `development`, `optional`, conforme a `schemas/backup.schema.json`.
- `packages` conserva la lista efectiva de paquetes (`packageId`, `source`, `version` opcional). No reconstruir el plan de restauración a partir de defaults que pueden cambiar después.
- El esquema permite una selección de grupos vacía. La interfaz deberá comunicarla claramente; no debe sustituirla silenciosamente por E+D+O.
- Los `configurationSets` se eligen **independientemente** de las categorías de paquetes. **Pendiente de contrato:** `backup.schema.json` aún no admite `selectedConfigurationSets`. Antes de respaldar/restaurar esas configuraciones, aprobar el campo, extender esquema y pruebas, y registrar la selección efectiva sin inferirla de E/D/O.

## Inmutabilidad y exportación

- Cada snapshot tiene ID único; nunca sobrescribir uno completado.
- `manifest.json` conserva equipo, fecha UTC, versión, selección efectiva de categorías, paquetes, archivos, hashes y exclusiones.
- `files/` utiliza rutas relativas normalizadas y destinos lógicos permitidos.
- Exportar ZIP con el mismo contenido lógico del snapshot, recuperable sin GitHub ni OneDrive.
- No ejecutar scripts incorporados en un ZIP no confiable.

## Integridad

Antes de restaurar, verificar esquema, tamaños y SHA-256 de todos los archivos; rechazar rutas absolutas, `..`, entradas duplicadas, enlaces peligrosos y destinos no permitidos. La integridad no prueba por sí sola la autenticidad.

## Aplicaciones y exclusiones

Congelar paquetes y fuentes elegidos. No garantizar disponibilidad futura de versiones retiradas. Excluir por defecto claves privadas, tokens, contraseñas y archivos personales fuera del alcance. Trilium requiere reconexión a Kubernetes; VMware Workstation y MobaXterm Professional mantienen pasos manuales.

## Catálogos

- **Local privado:** índice de snapshots y estado de integridad/sincronización.
- **Remoto GitHub público:** catálogo lógico cifrado, sin metadatos identificables visibles. La aplicación lo consulta antes de configurar OneDrive y solicita la clave custodiada en Dashlane.
- Publicar tras verificar respaldo y mediante autorización segura; un fallo de publicación deja el snapshot válido y el catálogo remoto pendiente.
- Una entrada remota no garantiza disponibilidad del respaldo.

## ZIP y cifrado

El cifrado del catálogo **no** cifra el ZIP. La política de cifrado de snapshots se definirá por separado; no afirmar que Windows Bootstrap los cifra hasta implementarlo y probarlo.

## Sincronización y recuperación

Distinguir `Verified` local de `SyncedConfirmed` con evidencia. Permitir ZIP manual como alternativa si GitHub, Dashlane u OneDrive no están disponibles. Ver `security-and-key-recovery.md`.
