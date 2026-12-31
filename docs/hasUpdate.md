# Windows Bootstrap - Handoff / HAS Update

**HAS = Hypothesis · Action · Status**  
**Última actualización:** 2026-12-30, Costa Rica.  
**Propósito:** recuperar contexto y decisiones sin repetir trabajo.

> **Para futuras sesiones:** leer este documento y `architecture.md`, `security-and-key-recovery.md`, `data-dictionary.md`, `backup-format.md`, `recovery-workflow.md`, `user-experience.md`, `acceptance-criteria.md`. Contrastar con Git y código real. Documentado ≠ implementado ≠ probado.

## Objetivo y alcance actual

Crear una consola interactiva C#/.NET autocontenida (`WindowsBootstrap.exe`) para **Respaldar** o **Restaurar** Windows por equipo y fecha, reutilizando PowerShell. **Primer caso funcional: ThinkPad T490 exclusivamente.** ThinkCentre y SteamPC quedan **diferidos**, no bloquean la primera versión. **NO formatear el ThinkPad hasta validar recuperación integral limpia.**

## Decisiones cerradas

- Repositorio público único `sesquivels/windows-bootstrap`, rama `main`; app futura en `app/WindowsBootstrap/`.
- `packages/essential.json`, `development.json`, `optional.json` son grupos compartidos; `machines/thinkpad-t490.json` ofrece E+D+O **predeterminados**.
- **Nueva decisión UX:** selector por teclado `E` Essential, `D` Development, `O` Optional; cada tecla alterna la categoría, `Enter` confirma, `Esc` cancela. Selección por operación, **no** persistir automáticamente como nuevo perfil.
- Elegir grupos de aplicaciones es **independiente** de elegir conjuntos de configuraciones a respaldar.
- El snapshot privado inmutable guarda en `manifest.json` la **selección efectiva** de grupos, paquetes y configuraciones; restaurar desde esa selección congelada, no desde defaults futuros.
- OneDrive DOM: raíz habitual `C:\mnt\oneDrive\DOM\Backups\WindowsBootstrap`, ruta variable en Windows limpio; no mover respaldos históricos de `PowerShellProfile`.
- GitHub: Releases y catálogo cifrado, nunca respaldos reales ni PII en claro. Dashlane custodia manualmente la clave; OpenBao fuera de alcance.
- ZIP permite recuperación alternativa. Conflictos: hash, respaldo del destino, verificación y autorización.
- C# coordina; PowerShell ejecuta. Documentar → implementar → probar → registrar.

## Evidencia y commits

- Base PowerShell v0.5.3. Etapa 6 `fc825168`, docs iniciales `f22e662`, seguridad `801b52be`, contratos `83fdf170`, HAS inicial `bed7b059`.
- HAS-002: esquemas `7656d39d`, pruebas `70c1929a`, corrección `1052947b`. **Validado por usuario en PowerShell 7.7.1: 4 PASS, 8 assertions, Exit Code 0.**
- HAS-003 ThinkPad: perfil `machines/thinkpad-t490.json` publicado en `97abc1e`; prueba corregida en `44b2efc`. **Evidencia del usuario:** `[PASS] thinkpad-t490`, `[PASS] invalid machineId rejected`, `[PASS] missing package group rejected`, `HAS-003: PASS (1 machine profile(s), 2 negative checks)`, Exit Code 0. El usuario revisó el JSON y aprobó sus campos y grupos E+D+O.
- `packages/inventory.json` existe localmente pero está excluido explícitamente por `.gitignore`; no publicarlo.
- Perfil PowerShell activo y repositorio coincidieron previamente SHA-256 `243239CF225C2937C1182252B2A19E81C19FD4238E0BB4197FB9483BDEC5DB27`.
- EXE, selector interactivo, catálogo cifrado operativo y restauración integral **no implementados**.

## HAS: Hypothesis / Action / Status

| ID | Hypothesis | Action | Status |
|---|---|---|---|
| HAS-001 | Contratos documentales coherentes | Revisión cruzada | Documentado; revisión final pendiente |
| HAS-002 | Esquemas JSON validan datos sintéticos | `tests/test-schemas.ps1` | **VALIDADO: 4 PASS, exit 0** |
| HAS-003 | ThinkPad usa paquetes compartidos y selección E/D/O por operación | Perfil aprobado y probado; definir UX, selección efectiva y pruebas del selector | **Perfil validado; alcance redefinido, selector pendiente** |
| HAS-004 | Catálogo cifrado descubre respaldos antes de OneDrive | Contrato criptográfico y prueba en Windows limpio | Diseño parcial |
| HAS-005 | Publicar sin token fijo en EXE | Autorización segura | Pendiente |
| HAS-006 | Restaurar ZIP sin GitHub/OneDrive | Validar integridad y rutas | Pendiente |
| HAS-007 | Reanudar tras reinicio | Estado persistente | Pendiente |
| HAS-008 | Terminal funciona desde Windows limpio | Inicialización `settings.json` y pwsh | Riesgo conocido |
| HAS-009 | OneDrive funciona con rutas distintas | Detección/selección y sincronización | Pendiente |
| HAS-010 | Reconstruir ThinkPad integralmente | Criterios de aceptación | Bloqueado; NO formatear |

## NEXT STEP: HAS-003 redefinido

1. **No** crear perfiles ThinkCentre/SteamPC en este ciclo; su implementación futura debe reutilizar el selector y motor del ThinkPad.
2. Acordar y documentar contrato de selección efectiva E/D/O y selección independiente de `configurationSets`, incluyendo cancelación y no persistencia de defaults.
3. Verificar si `backup.schema.json` necesita campos explícitos para grupos seleccionados; actualizar esquema, diccionario y pruebas **solo si es necesario**, sin romper HAS-002 silenciosamente.
4. Implementar selector de teclado en `app/WindowsBootstrap/` cuando comience el desarrollo C#; probar combinaciones, desmarcado, Enter y Esc antes de cerrar HAS-003.
5. Registrar evidencia real y commits aquí. **No declarar implementado un selector que solo está documentado.**

## Riesgos abiertos

- Contrato criptográfico y autorización GitHub; cifrado de ZIP separado del catálogo.
- Política de rollback, sincronización OneDrive, inicialización Terminal, reanudación y licencias manuales.

## Método de colaboración: Hypothesis → Action → Test → Status

**Decisión explícita del usuario, conservar en futuros chats.**

1. **Hypothesis (ambos):** definir objetivo, restricciones, criterios y evidencia; separar hechos de hipótesis.
2. **Propuesta (Copilot):** revisar GitHub y documentación actuales; explicar cambios y pedir aprobación para decisiones de alcance.
3. **Action (Copilot):** implementar directamente en GitHub autorizado, en commits enfocados, sin duplicar módulos ni publicar secretos o PII.
4. **Sincronización (usuario):** tras commits remotos, `git pull --ff-only origin main`; no mezclar cambios locales sin revisarlos.
5. **Test (ambos):** Copilot prepara pruebas reproducibles; el usuario ejecuta en ThinkPad cuando hace falta y comparte salida y exit code.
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
