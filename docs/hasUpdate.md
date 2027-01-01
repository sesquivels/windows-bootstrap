# Windows Bootstrap - Handoff / HAS Update

**HAS = Hypothesis · Action · Status**  
**Actualizado:** 2026-12-31, Costa Rica.  
**Propósito:** recuperar contexto, decisiones y evidencia sin repetir trabajo.

> **Futuras sesiones:** leer este documento y `architecture.md`, `security-and-key-recovery.md`, `data-dictionary.md`, `backup-format.md`, `recovery-workflow.md`, `user-experience.md`, `acceptance-criteria.md`. Verificar GitHub. Documentado ≠ implementado ≠ probado.

## Objetivo y alcance

Crear consola C#/.NET autocontenida (`WindowsBootstrap.exe`) para **Respaldar** o **Restaurar** Windows, reutilizando PowerShell. **Primera versión: ThinkPad T490 exclusivamente**. ThinkCentre y SteamPC diferidos. **NO formatear ThinkPad hasta validar recuperación integral limpia.**

## Decisiones cerradas

- Repositorio público `sesquivels/windows-bootstrap`, rama `main`; app futura en `app/WindowsBootstrap/`.
- Grupos compartidos `packages/essential.json`, `development.json`, `optional.json`; perfil `machines/thinkpad-t490.json` con defaults E+D+O.
- Selector: `E`, `D`, `O` alternan; Enter confirma; Esc cancela. Selección por operación, sin sobrescribir perfil.
- `configurationSets` se eligen **independientemente** de categorías de paquetes.
- Snapshot inmutable con `manifest.json`, hashes y ZIP. Manifiesto obligatorio: `selectedPackageGroups` (selección efectiva E/D/O), `selectedConfigurationSets` (configuraciones efectivas) y `packages` (lista efectiva). Los dos arrays de selección aceptan vacío y rechazan duplicados.
- OneDrive DOM: raíz habitual `C:\mnt\oneDrive\DOM\Backups\WindowsBootstrap`, variable tras formatear. No mover históricos `PowerShellProfile`.
- GitHub público: distribución y catálogo cifrado, sin respaldos reales ni PII en claro. Dashlane custodia clave manualmente; OpenBao excluido.
- ZIP offline alternativo. Conflictos: comparar hash, respaldar destino y solicitar autorización.
- C# coordina; PowerShell ejecuta. Documentar → implementar → probar → registrar.

## Evidencia y commits

- Base PowerShell v0.5.3; etapa 6 `fc825168`; docs iniciales `f22e662`; seguridad `801b52be`; contratos `83fdf170`; HAS inicial `bed7b059`.
- HAS-002: esquemas `7656d39d`, pruebas `70c1929a`, corrección `1052947b`; **usuario validó 4 PASS, 8 assertions, Exit Code 0, PowerShell 7.7.1**.
- HAS-003 ThinkPad: perfil `97abc1e`, test corregido `44b2efc`; **3 PASS, Exit Code 0**, perfil JSON aprobado por usuario.
- HAS-003 grupos: docs `2651125`, `selectedPackageGroups` `f5f8c42`, URI corregida y pruebas 4 PASS / 8 assertions, commit `a3e0ff62bf8e693bf2c9da5906285b24b8fdbc44`.
- HAS-003 configuraciones: primer intento `bb51e4c` introdujo esquema defectuoso (URI alterada y JSON truncado). En una corrección interactiva se sobrescribió temporalmente el archivo con `null`; se recuperó desde commit válido `a3e0ff62`, se añadió el campo mediante archivo temporal y se validó antes de reemplazar. **Usuario ejecutó `tests/test-schemas.ps1`: 4 PASS de esquemas + 5 PASS específicos (unknown, duplicate, missing, wrong-type rechazados; empty aceptado), Exit Code 0.** Commit local publicado por usuario y confirmado en GitHub: `3ecf0e01f5ec1b29d89a191b75a4b40a8d1a8f07`. Se verificó que la URI oficial y el campo obligatorio están presentes en GitHub.
- **Lección:** no reescribir esquemas completos por cambios pequeños; nunca serializar un objeto nulo; validar JSON y esquema antes de reemplazar; usar scripts `.ps1` completos en vez de pegar bloques `try/catch/finally` en consola; inspeccionar contenido después de publicar desde conector (URI puede alterarse).
- `packages/inventory.json` local está excluido por `.gitignore`; no publicar.
- Perfil PowerShell activo y repo coincidieron previamente SHA-256 `243239CF225C2937C1182252B2A19E81C19FD4238E0BB4197FB9483BDEC5DB27`.
- **EXE, selector C#, catálogo cifrado operativo y restauración integral no implementados.** Pruebas sintéticas no equivalen a recuperación integral.

## HAS: Hypothesis / Action / Status

| ID | Hypothesis | Action | Status |
|---|---|---|---|
| HAS-001 | Contratos documentales coherentes | Revisión cruzada | Documentado; revisión final pendiente |
| HAS-002 | Esquemas JSON validan datos sintéticos | `tests/test-schemas.ps1` | **VALIDADO (base)** |
| HAS-003 | Perfil ThinkPad y selecciones efectivas por operación | Perfil y esquemas probados; selector C# pendiente | **En progreso** |
| HAS-004 | Catálogo cifrado descubre respaldos antes de OneDrive | Contrato criptográfico y prueba en Windows limpio | Diseño parcial |
| HAS-005 | Publicar sin token fijo en EXE | Autorización segura | Pendiente |
| HAS-006 | Restaurar ZIP sin GitHub/OneDrive | Integridad y rutas | Pendiente |
| HAS-007 | Reanudar tras reinicio | Estado persistente | Pendiente |
| HAS-008 | Terminal funciona desde Windows limpio | Inicialización `settings.json` y pwsh | Riesgo conocido |
| HAS-009 | OneDrive funciona con rutas distintas | Selección y sincronización | Pendiente |
| HAS-010 | Reconstruir ThinkPad integralmente | Criterios de aceptación | Bloqueado; NO formatear |

## NEXT STEP: HAS-003

1. Sincronizar commit documental. No repetir pruebas de esquema sin cambios.
2. Implementar primer selector **de solo lectura** en `app/WindowsBootstrap/`: leer perfil ThinkPad, alternar E/D/O, seleccionar configuraciones por separado, Enter/Esc, mostrar plan efectivo sin instalar ni modificar Windows ni persistir defaults.
3. Preparar pruebas automatizadas de combinaciones, vacío, cancelación y no persistencia; usuario valida en ThinkPad.
4. Actualizar HAS con resultados y commit; no declarar selector implementado antes de prueba.
5. ThinkCentre/SteamPC siguen fuera de alcance.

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
