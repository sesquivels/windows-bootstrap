# Windows Bootstrap - Handoff / HAS Update

**HAS = Hypothesis · Action · Status**  
**Última actualización documental:** 2026-12-30 (Costa Rica).  
**Propósito:** permitir que otra sesión de Copilot o una persona retome el proyecto sin reconstruir el contexto ni repetir pruebas cerradas.

> **Instrucción para quien retome:** lee primero este archivo y después `architecture.md`, `security-and-key-recovery.md`, `data-dictionary.md`, `backup-format.md`, `recovery-workflow.md`, `user-experience.md` y `acceptance-criteria.md`. Contrasta las afirmaciones con `git status`, los archivos reales y los commits; este documento es un mapa de trabajo, no prueba de ejecución.

## 1. Objetivo del producto

Windows Bootstrap debe ser una **consola interactiva C#/.NET autocontenida** (`WindowsBootstrap.exe`) descargable desde GitHub Releases que permita **Respaldar** o **Restaurar** un entorno Windows por equipo y fecha. Reutiliza el motor PowerShell existente, manifiestos WinGet y perfiles; el primer caso completo es **Lenovo ThinkPad T490**. **No formatear el ThinkPad** hasta superar una restauración integral controlada.

## 2. Decisiones cerradas

- Repositorio público único: `sesquivels/windows-bootstrap`, rama `main`; código C# futuro en `app/WindowsBootstrap/`.
- Perfiles de máquina en `machines/`: ThinkPad T490, ThinkCentre y SteamPC; grupos compartidos en `packages/`.
- Snapshot privado inmutable: directorio versionado, `manifest.json`, archivos y hashes; exportación ZIP alternativa.
- Destino habitual de snapshots nuevos: `C:\mnt\oneDrive\DOM\Backups\WindowsBootstrap`. **No mover** respaldos históricos de `C:\mnt\oneDrive\DOM\Backups\PowerShellProfile`. En Windows limpio la ruta OneDrive puede ser distinta.
- GitHub público: distribución del EXE y **catálogo de descubrimiento cifrado**, no los respaldos ni datos personales identificables en claro.
- Dashlane: custodia manual de la clave/contraseña de recuperación. **No** integrar Dashlane por API ni incrustar secretos en el EXE. OpenBao está **fuera de alcance**.
- Recuperación: consultar catálogo remoto antes de configurar OneDrive; descifrar con clave consultada en Dashlane; seleccionar respaldo; localizar archivos en OneDrive o abrir ZIP.
- Conflictos: comparar hash, respaldar y verificar archivo de destino, pedir confirmación antes de reemplazar.
- C# coordina, PowerShell ejecuta. Documentación y esquemas antes de programar C#.
- No dar por confirmada la sincronización OneDrive solo porque un archivo existe localmente.

## 3. Línea base comprobable

- Base de scripts: PowerShell **v0.5.3**; los módulos existentes no se deben reescribir sin motivo.
- Commit etapa 6 con cambios de paquetes y respaldo de desarrollo: `fc825168`.
- Commit documentación inicial: `f22e662`.
- Commit de arquitectura y seguridad: `801b52be`.
- Último commit documental conocido antes de este archivo: `83fdf170` (`docs: align recovery contracts with encrypted GitHub catalog`).
- Carpetas existentes: `.vscode/`, `app/`, `config/`, `docs/`, `drivers/`, `machines/`, `packages/`, `profiles/`, `schemas/`, `scripts/`, `tests/`.
- Se verificó previamente igualdad SHA-256 del perfil PowerShell del repositorio y el activo en ThinkPad: `243239CF225C2937C1182252B2A19E81C19FD4238E0BB4197FB9483BDEC5DB27`. Esto no equivale a probar una restauración limpia.
- **No** se ha implementado ni validado todavía el EXE, el catálogo cifrado operativo, los cuatro esquemas ni la recuperación integral.

## 4. HAS: Hypothesis / Action / Status

| ID | Hypothesis (hipótesis o requisito a validar) | Action (acción verificable) | Status |
|---|---|---|---|
| HAS-001 | Los contratos documentales describen la UX y el almacenamiento aprobados | Revisar siete documentos y referencias cruzadas | **Documentado; revisión de consistencia pendiente** |
| HAS-002 | Los cuatro contratos JSON pueden representar perfiles, snapshots, catálogo y ejecución | Crear y validar `schemas/machine.schema.json`, `backup.schema.json`, `catalog.schema.json`, `recovery-state.schema.json` | **NEXT / No iniciado** |
| HAS-003 | Los paquetes existentes pueden reutilizarse por equipo sin duplicar instalación | Crear perfiles en `machines/`; validar referencias reales a `packages/` | **Pendiente** |
| HAS-004 | Un catálogo cifrado en GitHub permite descubrir respaldos antes de configurar OneDrive | Cerrar contrato criptográfico y autenticidad; implementar prueba de descifrado en Windows limpio | **Diseño parcial; no implementado** |
| HAS-005 | La publicación del catálogo no requiere un token permanente embebido | Diseñar autorización explícita y manejo de fallos/concurrencia | **Pendiente** |
| HAS-006 | Un snapshot puede restaurarse desde ZIP sin GitHub ni OneDrive | Validar estructura, integridad y protección contra rutas peligrosas | **Pendiente** |
| HAS-007 | Se puede reanudar una recuperación después de reiniciar | Implementar estado persistente fuera del snapshot y probar interrupción | **Pendiente** |
| HAS-008 | Windows Terminal se configura correctamente desde Windows limpio | Resolver inicialización de `settings.json`/perfil pwsh y verificar personalizaciones | **Riesgo conocido; pendiente** |
| HAS-009 | OneDrive DOM es accesible aunque la ruta local cambie | Implementar selección/detección de ruta y confirmar disponibilidad real | **Pendiente** |
| HAS-010 | El ThinkPad se reconstruye de forma verificable | Ejecutar criterios AC-001 a AC-021 aplicables y documentar evidencias | **Bloqueado por implementación; NO formatear** |

**Estados válidos del tablero:** `No iniciado`, `En progreso`, `Bloqueado`, `Pendiente de decisión`, `Validado`, `Descartado`. No marcar `Validado` sin evidencia reproducible.

## 5. NEXT STEP exacto

1. **Ahora:** crear los cuatro esquemas JSON en `schemas/` basados en el diccionario y documentos aprobados. Elegir JSON Schema Draft 2020-12, fijar campos obligatorios, enumeraciones, validación estricta y referencias entre entidades. **No inventar** campos secretos ni rutas personales.
2. Antes de cerrar `catalog.schema.json`, distinguir **catálogo lógico descifrado** del **sobre público cifrado**; documentar contrato criptográfico pendiente (KDF, algoritmo autenticado, salt/nonce, autenticidad y antirretroceso). Si requiere dos esquemas, justificar el cambio documental.
3. Validar los esquemas con ejemplos sintéticos **marcados como sintéticos**, sin afirmar que representan respaldos reales.
4. Publicar commit exclusivo de esquemas, sincronizar repositorio local.
5. Crear perfiles de ThinkPad, ThinkCentre y SteamPC en `machines/` usando nombres de paquetes realmente existentes; no asumir inventarios completos de los dos últimos.
6. Solo entonces iniciar la consola en `app/WindowsBootstrap/`, integrar PowerShell por etapas y realizar pruebas de aceptación.

## 6. Límites y decisiones abiertas

- Contrato criptográfico definitivo y rotación/recuperación de claves.
- Mecanismo autorizado de escritura en GitHub público sin token fijo.
- Cifrado o no de ZIP privados: **no confundir** con cifrado del catálogo.
- Política de rollback tras fallos de reemplazo.
- Detección fiable de sincronización OneDrive y reinicio/reanudación.
- Disponibilidad de versiones antiguas de paquetes y licencias manuales.

## 7. Política de trabajo para futuras sesiones

- **Primero verificar**, luego concluir. Diferenciar `documentado`, `implementado`, `probado` y `publicado`.
- Trabajar en pasos pequeños, con un objetivo y una comprobación por etapa.
- No repetir pruebas superadas si el código correspondiente no cambió.
- Antes de modificar GitHub: revisar rama y estado; si se publica remotamente, pedir `git pull --ff-only origin main` en la copia local antes de nuevos cambios.
- No hacer `git add .` a ciegas ni publicar archivos de respaldo, secretos o información personal.
- Actualizar **este archivo HAS** al cerrar cada hito: fecha, hipótesis, acción, resultado/evidencia, estado y próximo paso.
- Si el contexto se pierde, **no empezar de cero ni asumir que el proyecto está terminado**: consultar este handoff, documentación, árbol y commits.
