# Windows Bootstrap - Formato de respaldo

**Estado:** Diseño aprobado conceptualmente; formato universal todavía no implementado.

## Almacenamiento

Raíz habitual de nuevos respaldos: `C:\mnt\oneDrive\DOM\Backups\WindowsBootstrap`.

Organización lógica: `machines/{machineId}/{backupId}/`, con `manifest.json`, directorio `files/` y `logs/` opcional sin secretos. El catálogo local se guarda separado de los snapshots. Los respaldos históricos en `C:\mnt\oneDrive\DOM\Backups\PowerShellProfile` permanecen intactos.

La ruta `C:\mnt` es una preferencia del equipo actual, **no** una precondición para recuperar Windows: el usuario puede elegir una ruta OneDrive distinta tras el formateo.

## Inmutabilidad y exportación

- Cada snapshot tiene ID único; nunca sobrescribir uno completado.
- `manifest.json` contiene equipo, fecha UTC, versión, selección efectiva de paquetes, archivos, hashes y exclusiones.
- `files/` utiliza rutas relativas normalizadas y destinos lógicos permitidos.
- Exportar ZIP con el mismo contenido lógico del snapshot; debe poder abrirse sin GitHub ni OneDrive.
- No ejecutar scripts incorporados en un ZIP no confiable.

## Integridad

Antes de restaurar, verificar esquema, tamaños y SHA-256 de todos los archivos; rechazar rutas absolutas, `..`, entradas duplicadas, enlaces peligrosos y destinos no permitidos. Verificar integridad no equivale por sí solo a demostrar procedencia/autenticidad.

## Aplicaciones y exclusiones

Congelar en el manifiesto los paquetes y fuentes elegidos al respaldar. No garantizar disponibilidad futura de versiones retiradas. Excluir por defecto claves privadas, tokens, contraseñas y archivos personales fuera del alcance. Trilium requiere reconexión a Kubernetes; VMware Workstation y MobaXterm Professional conservan pasos manuales.

## Catálogos

- **Local privado:** referencia de snapshots creados y su estado de integridad y sincronización.
- **Remoto GitHub público:** versión cifrada del catálogo lógico, sin metadatos identificables visibles. La aplicación lo consulta antes de configurar OneDrive y solicita la clave custodiada en Dashlane.
- Publicar solo tras verificar el respaldo y con autorización segura; un fallo de publicación deja el snapshot válido y el catálogo remoto pendiente.
- Una entrada en GitHub no garantiza que el contenido exista en la nube.

## ZIP y cifrado

El cifrado del catálogo **no** protege automáticamente el ZIP. La política de cifrado de snapshots privados se definirá por separado; no se debe afirmar que estén cifrados por Windows Bootstrap hasta implementarlo y validarlo.

## Sincronización y recuperación

Distinguir `Verified` local de `SyncedConfirmed` con evidencia. Recuperación alternativa: abrir ZIP manualmente si no hay GitHub, Dashlane o OneDrive disponible. Ver `security-and-key-recovery.md`.
