# Windows Bootstrap - Formato de respaldo

**Estado:** Diseño pendiente de aprobación. Compatible conceptualmente con el respaldo de desarrollo existente, pero aún no implementado.

## 1. Estructura de snapshot

Cada snapshot tiene un directorio único bajo un equipo y fecha/ID:

- `manifest.json`: metadatos, paquetes, hashes, exclusiones.
- `files/`: configuraciones incluidas, con rutas relativas seguras.
- `logs/`: opcional, sin secretos.

La exportación ZIP contiene exactamente ese snapshot. Se puede recuperar sin GitHub ni OneDrive.

## 2. Inmutabilidad

Un snapshot terminado no se sobrescribe. Un nuevo respaldo crea otro ID. El ZIP y el directorio deben representar el mismo contenido lógico.

## 3. Integridad

Cada archivo tiene `relativePath`, `sizeBytes` y `sha256`. Antes de restaurar, verificar todos los archivos y rechazar rutas absolutas, `..`, entradas duplicadas y destinos no permitidos.

## 4. Aplicaciones

Guardar dentro de `manifest.json` la selección efectiva de paquetes y fuentes en el momento del respaldo. Los manifiestos generales de `packages/` pueden evolucionar sin alterar snapshots antiguos. No prometer reproducibilidad exacta de instaladores que ya no estén disponibles.

## 5. Datos excluidos

- Archivos personales: respaldados por el usuario, fuera de alcance.
- Claves privadas, contraseñas y tokens: no incluir por defecto.
- Trilium: instalar cliente y reconectar al servidor Kubernetes.
- VMware Workstation y MobaXterm Professional: instalación manual.

## 6. Almacenamiento

La ruta acordada para el respaldo existente es `C:\mnt\oneDrive\DOM\Backups\PowerShellProfile`; no moverla sin aprobación. El destino definitivo de snapshots generales está pendiente de decisión.

## 7. Catálogo

Un índice opcional puede anunciar `machineId`, `backupId`, fecha y estado. No debe ser requisito para abrir un ZIP local. Publicar metadatos en GitHub requiere autorización y un mecanismo de autenticación definido.

## 8. Sincronización

Copiar archivos a una carpeta OneDrive no demuestra que estén en la nube. La app debe distinguir verificación local de confirmación de sincronización; nunca informar `SyncedConfirmed` sin evidencia.
