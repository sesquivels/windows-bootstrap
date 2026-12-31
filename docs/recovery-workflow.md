# Windows Bootstrap - Flujo de recuperación

**Estado:** Diseño objetivo; el motor de reanudación y el EXE aún no están implementados.

## Descubrimiento en Windows limpio

1. Descargar `WindowsBootstrap.exe` desde GitHub Releases.
2. Elegir Restaurar.
3. Descargar el catálogo remoto cifrado desde el repositorio público, sin necesitar OneDrive ni `C:\mnt`.
4. Solicitar contraseña de recuperación consultada manualmente en Dashlane; no almacenarla en logs.
5. Descifrar y validar catálogo, formato y autenticidad según contrato criptográfico pendiente.
6. Mostrar equipos, fechas y respaldos disponibles según el índice; advertir que disponibilidad real todavía no está verificada.
7. Elegir snapshot y acceder a OneDrive DOM en su ruta real, configurando cuenta/sincronización cuando corresponda, o seleccionar ZIP local.
8. Verificar contenido, compatibilidad y plan antes de modificar Windows.

Si GitHub falla o no se puede descifrar el catálogo, ofrecer ZIP local; no bloquear toda recuperación.

## Ejecución

1. Comprobar Windows, red y WinGet; preparar PowerShell 7.
2. Presentar plan con paquetes, exclusiones, reinicios y tareas manuales; solicitar confirmación.
3. Gestionar actualizaciones y reinicios guardando estado.
4. Instalar aplicaciones de la selección congelada del snapshot.
5. Guiar configuración de OneDrive y Google Drive cuando aplique; no asumir rutas fijas.
6. Instalar y registrar fuente Meslo Nerd Font Mono.
7. Inicializar Windows Terminal de forma segura, configurar PowerShell 7 predeterminado.
8. Instalar PS-ColorScripts y restaurar perfil, tema y configuraciones.
9. Comparar archivos existentes; si difieren, respaldar y verificar destino, pedir confirmación, sustituir y verificar.
10. Completar pasos manuales y comprobar criterios de aceptación.

## Estados y reanudación

Estados: `Pending`, `Running`, `Completed`, `Attention`, `Skipped`, `Failed`, `RebootRequired`. Guardar `RecoveryRun` fuera del snapshot. No reiniciar sin consentimiento. Tras reiniciar, ofrecer continuar y revalidar etapas antes de omitirlas.

## Conflictos

Si hash coincide, omitir. Si difiere, generar respaldo del destino y verificarlo antes de preguntar si reemplazar. Cancelar preserva el original. Una falla de copia o verificación detiene la sustitución. La política completa de rollback sigue pendiente de diseño.

## Fallos y límites

- No declarar éxito si faltan pasos bloqueantes o sincronización necesaria.
- La ausencia de GitHub no impide ZIP.
- La existencia del catálogo remoto no prueba acceso a OneDrive.
- No ejecutar scripts arbitrarios del ZIP.
- `setup-terminal.ps1` aún necesita solución de inicialización limpia para `settings.json` y perfil pwsh.
- El cifrado del catálogo no equivale al cifrado de los respaldos privados.
