# Windows Bootstrap - Criterios de aceptación

**Estado:** Criterios definidos para pruebas futuras; ninguno se declara superado por esta documentación.

| ID | Criterio | Evidencia requerida |
|---|---|---|
| AC-001 | El EXE abre en Windows 11 limpio sin Git, PowerShell 7 ni .NET previamente instalados | Ejecución controlada |
| AC-002 | Permite seleccionar ThinkPad, ThinkCentre y SteamPC con planes diferenciados | Comparación con perfiles |
| AC-003 | Respaldo genera ID, manifest, archivos y hashes válidos | Snapshot inspeccionado |
| AC-004 | ZIP permite recuperación sin GitHub ni OneDrive | Prueba offline |
| AC-005 | GitHub público solo recibe catálogo cifrado sin datos personales ni secretos en claro | Inspección de artefacto e historial |
| AC-006 | Un ZIP o archivo alterado se rechaza | Prueba de manipulación |
| AC-007 | Se conserva y reanuda estado tras reinicio | Prueba interrumpida |
| AC-008 | OneDrive se configura explícitamente y se acepta una ruta distinta a `C:\mnt` | Recuperación con ruta alternativa |
| AC-009 | Se excluyen secretos y archivos personales fuera del alcance | Inventario inspeccionado |
| AC-010 | Windows Terminal abre PowerShell 7 por defecto con MesloLGL Nerd Font Mono | Verificación visual |
| AC-011 | El perfil inicia Oh My Posh, tema persistente, Fastfetch, PS-ColorScripts y PSReadLine Vi | Apertura real |
| AC-012 | Funciones y alias del perfil están disponibles | Comprobación funcional |
| AC-013 | Errores y pasos manuales no se presentan como éxito | Resumen y códigos de salida |
| AC-014 | VMware, MobaXterm y software licenciado se muestran como manuales | Plan y resumen |
| AC-015 | Se reconstruye ThinkPad T490 desde snapshot válido en entorno limpio | Prueba integral documentada |
| AC-016 | En Windows limpio, el catálogo cifrado se descarga y descifra con contraseña consultada en Dashlane, antes de configurar OneDrive | Prueba de descubrimiento remoto |
| AC-017 | Clave errónea, catálogo manipulado o versión no admitida no exponen datos ni permiten restauración insegura | Pruebas negativas |
| AC-018 | Si falla publicar en GitHub, el snapshot verificado permanece válido y la publicación queda pendiente | Fallo de red simulado |
| AC-019 | Un conflicto respalda y verifica el destino y solicita confirmación antes de reemplazar | Prueba de conflicto y cancelación |
| AC-020 | El programa no incluye secretos de descifrado ni tokens GitHub permanentes | Revisión de binario, código y configuración |
| AC-021 | La aplicación distingue verificación local de sincronización OneDrive confirmada | Prueba de estados |

## Definición de terminado

Primera versión ThinkPad: cumplir AC-001, AC-003 a AC-013, AC-015 a AC-021; AC-002 requiere selección de los tres perfiles, no restauración completa de ThinkCentre y SteamPC. AC-014 se documenta como alcance manual. Excepciones requieren aprobación explícita.

## No confundir

Las pruebas unitarias de v0.5.3 no sustituyen la recuperación integral. Documentar una condición no significa haberla implementado ni probado.
