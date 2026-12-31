# Windows Bootstrap - Flujo de recuperación

**Estado:** Diseño objetivo; el bootstrap actual no implementa reanudación completa.

## 1. Preparación

1. Descargar EXE desde GitHub Releases o disponer de una copia local.
2. Elegir máquina y respaldo desde OneDrive/catálogo o ZIP.
3. Validar esquema, integridad y compatibilidad; no ejecutar código arbitrario contenido en el ZIP.
4. Presentar plan, exclusiones y operaciones manuales; confirmar.

## 2. Ejecución

1. Comprobar Windows, red y WinGet.
2. Preparar PowerShell 7 y los componentes esenciales.
3. Gestionar actualizaciones y reinicios sin perder el progreso.
4. Instalar aplicaciones de los manifiestos congelados del snapshot.
5. Guiar configuración de OneDrive, incluidas las rutas bajo `C:\mnt`; conservar dependencia deliberada antes de restaurar el perfil.
6. Guiar Google Drive cuando aplique.
7. Instalar y registrar Meslo Nerd Font Mono.
8. Inicializar Windows Terminal y configurar PowerShell 7 predeterminado.
9. Instalar PS-ColorScripts y restaurar perfil/tema de PowerShell.
10. Restaurar configuraciones del snapshot sin sobrescrituras silenciosas.
11. Completar pasos manuales y ejecutar comprobación final de aceptación.

## 3. Estados

Pending → Running → Completed; o Attention, Skipped, Failed, RebootRequired. Una ejecución puede detenerse y reanudarse sin repetir etapas completadas si sus resultados siguen válidos.

## 4. Reinicios

Persistir `RecoveryRun` fuera del snapshot; después del reinicio, la app debe ofrecer continuar. No reiniciar automáticamente sin consentimiento explícito.

## 5. Conflictos

Antes de reemplazar configuraciones existentes: mostrar diferencias, respaldar destino, solicitar autorización y verificar el resultado. La política exacta de rollback debe documentarse antes de implementar.

## 6. Primer arranque de Terminal

El módulo actual requiere `settings.json` y perfil pwsh existentes. La nueva integración debe resolver su inicialización segura en Windows limpio y luego aplicar fuente, perfil y accesos directos.

## 7. Fallos

Registrar etapa, error y siguiente acción. Un error bloqueante no debe reportarse como recuperación exitosa. Las etapas manuales deben mostrarse como pendientes, no como completadas.
