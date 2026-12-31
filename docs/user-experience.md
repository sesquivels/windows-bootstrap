# Windows Bootstrap - Experiencia de usuario

**Estado:** Contrato funcional objetivo; aplicación pendiente.

## Inicio

`WindowsBootstrap.exe` debe abrir en Windows 11 limpio sin requerir Git, PowerShell 7 ni runtime .NET instalado por separado. Consola interactiva navegable por teclado.

1. Crear respaldo
2. Restaurar equipo
3. Consultar respaldos
4. Ver estado / continuar operación
5. Salir

Sugerir equipo por hardware sin impedir elección manual.

## Crear respaldo

1. Seleccionar ThinkPad T490, ThinkCentre o SteamPC.
2. Mostrar conjuntos de configuración, paquetes y exclusiones; confirmar.
3. Proponer `C:\mnt\oneDrive\DOM\Backups\WindowsBootstrap` como destino habitual, permitiendo seleccionar otra ruta válida.
4. Crear snapshot inmutable, manifest y hashes; ofrecer ZIP.
5. Mostrar resultado local, estado de sincronización y errores.
6. Actualizar catálogo local, cifrar y publicar catálogo en GitHub con autorización segura; si falla, indicar `Publicación pendiente` sin invalidar respaldo.

## Restaurar equipo

1. Seleccionar **Catálogo GitHub cifrado** o **Abrir ZIP local**.
2. Si se usa GitHub, descargar catálogo sin requerir OneDrive.
3. Solicitar contraseña de recuperación, consultada por el usuario en Dashlane; no integrarse con Dashlane ni mostrar la contraseña.
4. Descifrar y mostrar equipo, fechas e IDs; distinguir `Registrado` de `Archivo localizado` y `Integridad verificada`.
5. Solicitar configuración de OneDrive y ubicación real del respaldo o seleccionar ZIP.
6. Validar contenido y presentar plan de instalación, configuración, tareas manuales y reinicios.
7. Confirmar, ejecutar, reanudar tras reinicios y mostrar resultado detallado.
8. Ante conflicto de archivos, respaldar y verificar original, luego preguntar antes de reemplazar.

## Resultado esperado ThinkPad

Windows Terminal abre PowerShell 7 con MesloLGL Nerd Font Mono, Oh My Posh, tema persistente, PSReadLine Vi, Fastfetch, PS-ColorScripts y funciones del perfil restaurado.

## Mensajes y accesibilidad

Distinguir `Listo`, `Requiere atención`, `Omitido`, `Falló`, `Reinicio requerido`, `Publicación pendiente`. Ninguna acción destructiva sin confirmación. Nunca registrar secretos. Si falla GitHub o Dashlane no está accesible, ofrecer ZIP local; si OneDrive no está configurado, explicar el paso manual.

## Fuera de alcance

Interfaz gráfica, integración directa con Dashlane, OpenBao, copia de archivos personales generales, instalación automática de MobaXterm Professional y VMware Workstation, y migración automática de Trilium.
