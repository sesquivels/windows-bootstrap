# Windows Bootstrap - Experiencia de usuario

**Estado:** Contrato funcional propuesto, pendiente de aprobación.

## 1. Inicio

La aplicación `WindowsBootstrap.exe` debe funcionar en Windows 11 recién instalado sin exigir PowerShell 7, Git ni .NET previamente instalados. La distribución objetivo es un ejecutable .NET autónomo.

Menú:

1. Crear respaldo
2. Restaurar equipo
3. Consultar respaldos
4. Ver estado / continuar operación
5. Salir

Se propone detectar el hardware para sugerir equipo, sin impedir elegirlo manualmente.

## 2. Crear respaldo

- Seleccionar equipo: ThinkPad T490, ThinkCentre, SteamPC u otro perfil futuro.
- Mostrar fuentes que serán capturadas y exclusiones.
- Elegir destino aprobado; por defecto conservar la ruta DOM acordada para el ThinkPad mientras se define una raíz general.
- Mostrar tamaño estimado, advertencias sobre secretos y confirmación.
- Ejecutar capturas, hashes y manifiesto; no sobrescribir snapshots.
- Permitir exportar ZIP.
- Mostrar ID, fecha real, destino, archivos, errores y estado de sincronización (no inferir sincronización de la mera copia local).

## 3. Restaurar

- Seleccionar equipo y origen: catálogo/OneDrive o ZIP local.
- Mostrar snapshots por fecha, ID y estado de integridad.
- Validar esquema, hashes y compatibilidad antes de instalar.
- Presentar plan con aplicaciones, configuraciones, acciones manuales, reinicios y exclusiones.
- Pedir confirmación explícita antes de modificar el equipo.
- Mostrar progreso por etapa y conservar un registro para reanudar.
- Ante reinicio, detenerse de forma segura y ofrecer continuar posteriormente.
- Al finalizar, mostrar éxito, tareas manuales y fallos sin ocultarlos.

## 4. Experiencia de aceptación del ThinkPad

Al abrir Windows Terminal tras la recuperación, debe iniciarse PowerShell 7 como perfil predeterminado con MesloLGL Nerd Font Mono, Oh My Posh, tema persistente, PSReadLine Vi, Fastfetch, PS-ColorScripts y las funciones del perfil restaurado.

## 5. Mensajes y accesibilidad

- Lenguaje claro; diferenciar `Listo`, `Requiere atención`, `Omitido`, `Falló` y `Reinicio requerido`.
- Navegación por teclado; ninguna acción destructiva sin confirmación.
- Nunca mostrar secretos en pantalla ni logs.
- Si no hay OneDrive o GitHub, permitir ZIP local y explicar qué falta.

## 6. Fuera de alcance inicial

Interfaz gráfica, copia de archivos personales, instalación automática de MobaXterm Professional y VMware Workstation, y migración automática de la base de Trilium.
