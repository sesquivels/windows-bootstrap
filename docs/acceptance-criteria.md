# Windows Bootstrap - Criterios de aceptación

**Estado:** Propuesta de criterios verificables; no implica que las pruebas estén completadas.

| ID | Criterio | Evidencia requerida |
|---|---|---|
| AC-001 | El EXE abre en Windows 11 limpio sin Git, PowerShell 7 ni .NET preinstalados | Inicio real en entorno controlado |
| AC-002 | Se puede seleccionar ThinkPad, ThinkCentre o SteamPC y obtener un plan específico | Planes comparados con perfiles |
| AC-003 | Respaldo crea ID único, `manifest.json`, archivos y hashes válidos | Snapshot inspeccionado |
| AC-004 | Se puede exportar ZIP y recuperarlo sin GitHub/OneDrive | Recuperación offline controlada |
| AC-005 | El catálogo no incluye secretos y su ausencia no impide ZIP local | Revisión de contenido y flujo offline |
| AC-006 | Se detectan archivos alterados y se rechaza la restauración | ZIP alterado rechazado |
| AC-007 | Se conserva el estado después de un reinicio y se reanuda sin repetir etapas válidas | Recuperación interrumpida/reanudada |
| AC-008 | OneDrive requiere configuración explícita y sus dependencias se respetan | Estado de bloqueo/continuación |
| AC-009 | El respaldo no incluye claves privadas ni datos personales fuera del alcance | Inventario de contenido |
| AC-010 | Terminal abre PowerShell 7 por defecto, con Meslo Nerd Font Mono | Apertura visual después de restauración |
| AC-011 | El perfil inicia Oh My Posh con tema persistente, Fastfetch, PS-ColorScripts y PSReadLine Vi | Apertura de pwsh con perfil real |
| AC-012 | Funciones y alias personalizados están disponibles sin pasos manuales | Comprobación funcional |
| AC-013 | Los errores de instalación se reportan sin falso éxito | Resumen de etapas y código de salida |
| AC-014 | VMware, MobaXterm y pasos licenciados permanecen manuales | Plan y resumen muestran intervención |
| AC-015 | Se puede reconstruir el ThinkPad T490 desde snapshot válido en un entorno limpio | Prueba integral documentada |

## Definición de terminado

La primera versión utilizable se considera lista cuando AC-001, AC-003 a AC-013 y AC-015 se cumplen para ThinkPad T490; AC-002 debe demostrar selección de perfiles sin exigir reconstrucción completa de los otros dos equipos en el primer lanzamiento. Las excepciones requieren aprobación explícita y documentación.

## No confundir

Las pruebas unitarias de v0.5.3 no sustituyen la aceptación integral. Tampoco se requiere repetirlas cuando no se cambian sus componentes.
