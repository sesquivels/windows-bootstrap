# Windows Bootstrap - Experiencia de usuario

**Estado:** contrato de UX aprobado; selector C# todavía no implementado.

## Inicio

`WindowsBootstrap.exe` debe abrir en Windows 11 limpio sin Git, PowerShell 7 ni runtime .NET instalado por separado. Menú navegable por teclado:

1. Crear respaldo
2. Restaurar equipo
3. Consultar respaldos
4. Ver estado / continuar operación
5. Salir

Primera versión: **ThinkPad T490**. La arquitectura admite perfiles adicionales en el futuro, pero no implementaremos ThinkCentre ni SteamPC en este ciclo.

## Selección interactiva de paquetes

Al respaldar, mostrar los grupos del perfil y su estado inicial. Para ThinkPad T490: **E, D y O seleccionados**.

| Tecla | Grupo | Acción |
|---|---|---|
| `E` | Essential | Alternar seleccionado/no seleccionado |
| `D` | Development | Alternar seleccionado/no seleccionado |
| `O` | Optional | Alternar seleccionado/no seleccionado |
| `Enter` | Confirmar | Aceptar selección actual |
| `Esc` | Cancelar | Volver sin cambios |

La selección debe reflejarse visualmente después de cada pulsación. El usuario puede elegir E+D, solo E, E+D+O u otra combinación; antes de ejecutar se presenta un resumen. **La selección se aplica únicamente a la operación actual y no sobrescribe `machines/thinkpad-t490.json`.**

A continuación se muestra una **selección independiente de configuraciones a respaldar**, basada en `configurationSets` (PowerShell, Windows Terminal, fuentes, PS-ColorScripts, desarrollo). Elegir D no obliga a respaldar todas las configuraciones de desarrollo.

La selección efectiva de grupos, paquetes y configuraciones se registra en el snapshot y en su `manifest.json`; los perfiles son valores predeterminados, no evidencia histórica.

## Crear respaldo

1. Seleccionar ThinkPad T490 y revisar exclusiones.
2. Elegir grupos con E/D/O y confirmar.
3. Elegir configuraciones que se desean capturar y confirmar.
4. Elegir destino, habitualmente `C:\mnt\oneDrive\DOM\Backups\WindowsBootstrap`, permitiendo ruta alternativa.
5. Mostrar plan y advertencias sobre secretos; pedir confirmación.
6. Crear snapshot inmutable, hashes y manifiesto; ofrecer ZIP.
7. Mostrar estado local, sincronización y publicación remota por separado.
8. Cifrar y publicar catálogo en GitHub mediante autorización segura; si falla, mostrar `Publicación pendiente` sin invalidar respaldo.

## Restaurar

1. Seleccionar catálogo cifrado GitHub o ZIP local.
2. Si se usa GitHub, descargar antes de configurar OneDrive; solicitar clave consultada manualmente en Dashlane.
3. Descifrar, mostrar respaldos y distinguir `Registrado`, `Localizado`, `Verificado`.
4. Localizar contenido OneDrive en su ruta real o abrir ZIP.
5. Mostrar grupos **efectivamente guardados** en el respaldo, aplicaciones y configuraciones, más pasos manuales y reinicios. No sustituirlos silenciosamente por los valores actuales del perfil.
6. Verificar y confirmar antes de modificar Windows.
7. Ejecutar, reanudar tras reinicios y mostrar resultado real.
8. Ante conflicto, respaldar y verificar el original antes de pedir confirmación para reemplazar.

## Aceptación ThinkPad

Windows Terminal debe abrir PowerShell 7 por defecto con MesloLGL Nerd Font Mono, Oh My Posh, tema persistente, PSReadLine Vi, Fastfetch, PS-ColorScripts y funciones personalizadas.

## Accesibilidad y límites

Mensajes claros: `Listo`, `Requiere atención`, `Omitido`, `Falló`, `Reinicio requerido`, `Publicación pendiente`. Nunca registrar secretos ni realizar cambios destructivos sin confirmación.

Fuera de alcance: interfaz gráfica, integración directa Dashlane, OpenBao, archivos personales generales, instalación automática de MobaXterm Professional/VMware Workstation, migración de Trilium y perfiles completos de ThinkCentre/SteamPC en esta primera versión.
