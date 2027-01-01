# Windows Bootstrap - Formato de respaldo

**Estado:** Contrato de diseño; snapshots universales y restauración integral todavía no implementados.

## Almacenamiento

Raíz habitual: `C:\mnt\oneDrive\DOM\Backups\WindowsBootstrap`.

Organización lógica: `machines/{machineId}/{backupId}/`, con `manifest.json`, `files/` y `logs/` opcional sin secretos. Catálogo local separado. No mover históricos en `C:\mnt\oneDrive\DOM\Backups\PowerShellProfile`.

`C:\mnt` no es requisito de recuperación: después de formatear se elegirá la ubicación real de OneDrive.

## Selección efectiva y manifiesto

- `machines/thinkpad-t490.json` define **defaults** E+D+O. La interfaz permite alternar E/D/O, confirmar con Enter o cancelar con Esc.
- La selección confirmada afecta **solo a la operación actual** y no reescribe el perfil.
- Cada snapshot nuevo requiere `selectedPackageGroups`: array de valores únicos `essential`, `development`, `optional`.
- Cada snapshot nuevo requiere también **`selectedConfigurationSets`**: array independiente de valores únicos `powershell-profile`, `windows-terminal`, `nerd-fonts`, `ps-colorscripts`, `development-settings`.
- Ambos arrays admiten vacío y deben representar la selección efectiva confirmada, no los defaults. El selector debe comunicar explícitamente una selección vacía.
- `packages` conserva lista efectiva de paquetes (`packageId`, `source`, `version` opcional). No reconstruir plan de restauración desde defaults que pueden cambiar después.
- Las configuraciones seleccionadas no se infieren de las categorías E/D/O. Al restaurar, usar la selección congelada del manifiesto y verificar los archivos disponibles.
- El esquema y cinco comprobaciones adicionales de `selectedConfigurationSets` pasaron en PowerShell 7.7.1, Exit Code 0, commit `3ecf0e01`. **Aún no existe implementación funcional de respaldo.**

## Inmutabilidad y exportación

- Cada snapshot tiene ID único; nunca sobrescribir uno completado.
- `manifest.json` conserva equipo, fecha UTC, versión, selecciones efectivas, paquetes, archivos, hashes y exclusiones.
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
- Publicar tras verificar respaldo y mediante autorización segura; un fallo de publicación deja snapshot válido y catálogo remoto pendiente.
- Una entrada remota no garantiza disponibilidad del respaldo.

## ZIP y cifrado

El cifrado del catálogo **no** cifra el ZIP. La política de cifrado de snapshots se definirá por separado; no afirmar que Windows Bootstrap los cifra hasta implementarlo y probarlo.

## Sincronización y recuperación

Distinguir `Verified` local de `SyncedConfirmed` con evidencia. Permitir ZIP manual como alternativa si GitHub, Dashlane u OneDrive no están disponibles. Ver `security-and-key-recovery.md`.
