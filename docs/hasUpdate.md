# Windows Bootstrap - Handoff / HAS Update

**HAS = Hypothesis · Action · Status**  
**Actualizado:** 2026-12-30, Costa Rica.  
**Propósito:** recuperar contexto y decisiones sin repetir trabajo.

> **Para futuras sesiones:** leer este documento y `architecture.md`, `security-and-key-recovery.md`, `data-dictionary.md`, `backup-format.md`, `recovery-workflow.md`, `user-experience.md`, `acceptance-criteria.md`. Contrastar con Git y código real. Documentado ≠ implementado ≠ probado.

## Objetivo y alcance

Crear consola interactiva C#/.NET autocontenida (`WindowsBootstrap.exe`) para **Respaldar** o **Restaurar** Windows por equipo y fecha, reutilizando PowerShell. **Primera versión funcional: ThinkPad T490 exclusivamente.** ThinkCentre y SteamPC diferidos. **NO formatear ThinkPad hasta validar recuperación integral limpia.**

## Decisiones cerradas

- Repositorio público `sesquivels/windows-bootstrap`, rama `main`; app futura en `app/WindowsBootstrap/`.
- `packages/essential.json`, `development.json`, `optional.json` son grupos compartidos; `machines/thinkpad-t490.json` define E+D+O **predeterminados**.
- Selector por teclado: `E`, `D`, `O` alternan grupos; `Enter` confirma; `Esc` cancela. Selección por operación, sin sobrescribir el perfil.
- Elegir grupos de aplicaciones es independiente de elegir `configurationSets` a respaldar.
- Snapshot privado inmutable con `manifest.json`, hashes y ZIP. El manifiesto incluye **`selectedPackageGroups`** (selección efectiva, no defaults) y `packages` (paquetes efectivos). Restauración usa selección congelada.
- OneDrive DOM: raíz habitual `C:\mnt\oneDrive\DOM\Backups\WindowsBootstrap`; ruta variable en Windows limpio. No mover históricos `PowerShellProfile`.
- GitHub: Releases y catálogo cifrado, sin respaldos reales ni PII en claro. Dashlane custodia clave manualmente; OpenBao fuera de alcance.
- ZIP alternativa offline. Conflictos: comparar hash, respaldar destino, verificar y pedir autorización.
- C# coordina; PowerShell ejecuta. Documentar → implementar → probar → registrar.

## Evidencia y commits

- Base PowerShell v0.5.3. Etapa 6 `fc825168`, docs iniciales `f22e662`, seguridad `801b52be`, contratos `83fdf170`, HAS inicial `bed7b059`.
- HAS-002: esquemas `7656d39d`, pruebas `70c1929a`, corrección `1052947b`. **Validado por usuario en PowerShell 7.7.1: 4 PASS, 8 assertions, Exit Code 0.**
- HAS-003 ThinkPad: perfil publicado `97abc1e`, prueba corregida `44b2efc`. **Usuario:** `[PASS] thinkpad-t490`, `[PASS] invalid machineId rejected`, `[PASS] missing package group rejected`, `HAS-003: PASS (1 machine profile(s), 2 negative checks)`, Exit Code 0. JSON aprobado por el usuario.
- HAS-003 contrato de selección: docs `2651125`; `selectedPackageGroups` añadido a `schemas/backup.schema.json` y regresión actualizada en `f5f8c42`. **Regresión inicial:** 3 PASS, 1 FAIL (`backup: Cannot parse the JSON schema`). Se comprobó URI `$schema` alterada; usuario la corrigió localmente. **Regresión posterior:** 4 PASS, 8 assertions; commit de corrección confirmado en GitHub: `a3e0ff62bf8e693bf2c9da5906285b24b8fdbc44`.
- HAS-003 documentación de selección efectiva: `data-dictionary.md` y `backup-format.md` alineados con el esquema. **Documentado, no probado como aplicación.** El contrato actual no tiene `selectedConfigurationSets`; extensión y pruebas pendientes antes de implementar respaldo de configuraciones.
- Esta evidencia prueba casos sintéticos de esquema, **no** el selector C# ni la restauración integral. Evitar reintroducir metadatos `$schema` alterados al publicar desde conectores; validar el contenido recuperado.
- `packages/inventory.json` existe localmente y está excluido por `.gitignore`; no publicar.
- Perfil PowerShell activo y repositorio coincidieron previamente SHA-256 `243239CF225C2937C1182252B2A19E81C19FD4238E0BB4197FB9483BDEC5DB27`.
- EXE, selector interactivo, catálogo cifrado operativo y restauración integral **no implementados**.

## HAS: Hypothesis / Action / Status

| ID | Hypothesis | Action | Status |
|---|---|---|---|
| HAS-001 | Contratos documentales coherentes | Revisión cruzada | Documentado; revisión final pendiente |
| HAS-002 | Esquemas JSON validan datos sintéticos | `tests/test-schemas.ps1` | **VALIDADO: 4 PASS, exit 0 (base)** |
| HAS-003 | ThinkPad usa grupos compartidos y selección E/D/O por operación | Perfil y contrato probados; docs alineados; selector pendiente | **En progreso** |
| HAS-004 | Catálogo cifrado descubre respaldos antes de OneDrive | Contrato criptográfico y prueba en Windows limpio | Diseño parcial |
| HAS-005 | Publicar sin token fijo en EXE | Autorización segura | Pendiente |
| HAS-006 | Restaurar ZIP sin GitHub/OneDrive | Integridad y rutas | Pendiente |
| HAS-007 | Reanudar tras reinicio | Estado persistente | Pendiente |
| HAS-008 | Terminal funciona desde Windows limpio | Inicialización `settings.json` y pwsh | Riesgo conocido |
| HAS-009 | OneDrive funciona con rutas distintas | Selección y sincronización | Pendiente |
| HAS-010 | Reconstruir ThinkPad integralmente | Criterios de aceptación | Bloqueado; NO formatear |

## NEXT STEP: HAS-003

1. No crear perfiles ThinkCentre/SteamPC en este ciclo.
2. `selectedPackageGroups` ya está en esquema y documentación. **Pendiente de decisión:** registrar selección efectiva de configuraciones mediante `selectedConfigurationSets` (no existe en el esquema actual); aprobar alcance, modificar esquema y tests antes de implementarla.
3. Comprobar que `backup.schema.json` conserve la URI oficial de Draft 2020-12; no editar el esquema innecesariamente.
4. Implementar selector de teclado E/D/O en `app/WindowsBootstrap/` cuando comience C#; probar combinaciones, Enter, Esc, no persistencia y plan efectivo.
5. Registrar evidencia y commits; **no declarar selector implementado solo por tenerlo documentado**.

## Riesgos abiertos

Contrato criptográfico, autorización GitHub, cifrado ZIP independiente, rollback, sincronización OneDrive, inicialización Terminal, reanudación y licencias manuales.

## Método de colaboración: Hypothesis → Action → Test → Status

**Decisión explícita del usuario; conservar en futuros chats.**

1. **Hypothesis (ambos):** definir objetivo, restricciones, criterios y evidencia; separar hechos de hipótesis.
2. **Propuesta (Copilot):** revisar GitHub/documentación; explicar cambios y pedir aprobación para decisiones de alcance.
3. **Action (Copilot):** implementar directamente en GitHub autorizado, en commits enfocados, sin duplicar módulos ni publicar secretos o PII.
4. **Sincronización (usuario):** tras commits remotos, `git pull --ff-only origin main`; no mezclar cambios locales sin revisarlos.
5. **Test (ambos):** Copilot prepara pruebas reproducibles; usuario ejecuta en ThinkPad cuando hace falta y comparte salida y exit code.
6. **Corrección (ambos):** diagnosticar causa con evidencia y repetir solo pruebas afectadas.
7. **Status (Copilot):** registrar evidencia, entorno, límites, commit y NEXT; marcar Validado solo con pruebas satisfactorias.
8. **Continuidad:** un HAS a la vez; no repetir validaciones sin cambios relevantes.

### Reglas

- Documentado ≠ Implementado ≠ Probado ≠ Publicado.
- No inventar resultados ni afirmar ejecución en ThinkPad sin evidencia del usuario.
- No usar `git add .` a ciegas ni sobrescribir trabajo local no publicado.
- Preferir scripts completos y verificables cuando se soliciten.
- Actualizar HAS al cerrar hitos: **Hypothesis, Action, Test, Status, Evidence, Commit, NEXT**.

### Texto de arranque para chat nuevo

> Trabajamos en `sesquivels/windows-bootstrap`. Lee `docs/hasUpdate.md` y documentos referenciados; verifica GitHub. Conserva Hypothesis → Action → Test → Status: propones, apruebo, implementas en GitHub, yo pruebo en equipo real, analizamos y actualizas HAS. No repitas pruebas validadas ni inventes resultados. Continúa desde NEXT.
