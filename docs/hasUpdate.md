# Windows Bootstrap - Handoff / HAS Update

**HAS = Hypothesis · Action · Status**  
**Última actualización:** 2026-12-30, Costa Rica.  
**Propósito:** recuperar contexto y decisiones sin repetir trabajo.

> **Para futuras sesiones:** leer este documento y `architecture.md`, `security-and-key-recovery.md`, `data-dictionary.md`, `backup-format.md`, `recovery-workflow.md`, `user-experience.md`, `acceptance-criteria.md`. Contrastar con Git y el código real. Documentado ≠ implementado ≠ probado.

## Objetivo

Una consola interactiva autocontenida C#/.NET (`WindowsBootstrap.exe`) descargable desde GitHub Releases que permita **Respaldar** o **Restaurar** Windows por equipo y fecha. Reutiliza PowerShell y los paquetes existentes. **ThinkPad T490 es el primer objetivo integral; NO formatear hasta validar recuperación limpia.** ThinkCentre y SteamPC tendrán perfiles propios.

## Decisiones cerradas

- Repositorio único público `sesquivels/windows-bootstrap`, rama `main`, app futura en `app/WindowsBootstrap/`.
- Perfiles en `machines/`; grupos reutilizables en `packages/`.
- Snapshots privados inmutables con `manifest.json`, hashes y exportación ZIP.
- OneDrive DOM: nuevos respaldos habitualmente en `C:\mnt\oneDrive\DOM\Backups\WindowsBootstrap`; no alterar los históricos en `PowerShellProfile`. En Windows limpio la ruta puede variar.
- GitHub: catálogo de descubrimiento **cifrado** y distribución del EXE; nunca respaldos reales ni PII en claro.
- Dashlane: custodia manual de la clave; no integración API. OpenBao fuera de alcance. No incrustar secretos ni tokens en el EXE.
- Descubrir respaldos desde GitHub antes de configurar OneDrive; ofrecer ZIP como alternativa.
- Conflictos: comparar hash, respaldar y verificar destino, pedir confirmación antes de reemplazar.
- C# coordina; PowerShell ejecuta. Documentar y validar contratos antes de implementar.

## Línea base y evidencia

- PowerShell v0.5.3 existente. Commits: etapa 6 `fc825168`, documentación `f22e662`, seguridad `801b52be`, contratos `83fdf170`, handoff inicial `bed7b059`.
- HAS-002: esquemas creados en `7656d39d`; pruebas en `70c1929a`; corrección de metadatos en `1052947bbfbe478547e6425a11e840f72a8416c5`.
- **Evidencia HAS-002 (usuario, ThinkPad T490, PowerShell 7.7.1):** `[PASS] machine`, `[PASS] backup`, `[PASS] catalog`, `[PASS] recovery-state`; `HAS-002: PASS (4 schema cases, 8 assertions)`; `$LASTEXITCODE = 0`.
- El fallo inicial `Cannot parse the JSON schema` se debió a metadatos URL de `$schema` alterados; se corrigieron los cuatro archivos y se eliminó `$id`; se repitió la prueba satisfactoriamente.
- Esta evidencia cubre **cuatro casos sintéticos válidos y cuatro inválidos**, no una auditoría exhaustiva de seguridad ni una restauración real.
- El perfil PowerShell del repositorio coincidió previamente con el activo: SHA-256 `243239CF225C2937C1182252B2A19E81C19FD4238E0BB4197FB9483BDEC5DB27`.
- El EXE, catálogo cifrado operativo y restauración integral aún **no están implementados**.

## HAS: Hypothesis / Action / Status

| ID | Hypothesis | Action | Status |
|---|---|---|---|
| HAS-001 | Contratos documentales coherentes | Revisión cruzada de documentos | Documentado; revisión final pendiente |
| HAS-002 | Cuatro esquemas JSON aceptan datos válidos y rechazan inválidos | `tests/test-schemas.ps1`, 8 comprobaciones | **VALIDADO: 4 PASS, exit 0, publicado** |
| HAS-003 | Reutilizar paquetes por equipo sin duplicarlos | Crear perfiles `machines/` y validar referencias reales | **NEXT / En preparación** |
| HAS-004 | Catálogo cifrado descubre respaldos antes de OneDrive | Contrato criptográfico y prueba en Windows limpio | Diseño parcial |
| HAS-005 | Publicar sin token permanente en EXE | Autorización segura, errores y concurrencia | Pendiente |
| HAS-006 | Restaurar desde ZIP sin GitHub ni OneDrive | Validar integridad y rutas seguras | Pendiente |
| HAS-007 | Reanudar tras reinicio | Estado persistente y prueba de interrupción | Pendiente |
| HAS-008 | Terminal funciona desde Windows limpio | Inicialización `settings.json` y perfil pwsh | Riesgo conocido |
| HAS-009 | OneDrive funciona con rutas distintas | Detección/selección y confirmación de sincronización | Pendiente |
| HAS-010 | Reconstruir ThinkPad integralmente | Criterios AC aplicables y evidencia | Bloqueado; NO formatear |

## NEXT STEP: HAS-003

1. Leer **contenido real** de `packages/essential.json`, `development.json`, `optional.json`, `inventory.json` y `schemas/machine.schema.json` antes de elegir referencias.
2. Crear perfiles en `machines/` para ThinkPad T490, ThinkCentre y SteamPC. No inventar inventarios ni declarar completos los dos últimos; registrar lo que falta confirmar.
3. Comprobar que cada grupo y paquete referenciado existe, que las exclusiones se aplican y que los perfiles cumplen `machine.schema.json`.
4. Agregar pruebas reproducibles con casos positivos y negativos, sin datos personales.
5. Publicar cambios en commit dedicado, registrar evidencia aquí y pasar al siguiente HAS.

## Abierto / riesgos

- Formato del sobre público cifrado, KDF, autenticidad/antirretroceso y rotación de claves.
- Autorización de escritura GitHub sin token embebido.
- Política de cifrado de ZIP (distinta del catálogo), rollback y sincronización OneDrive.
- Inicialización de Terminal, reanudación y licencias manuales.

## Método de colaboración: Hypothesis → Action → Test → Status

**Este método es una decisión explícita del usuario. Debe conservarse en sesiones futuras.**

1. **Hypothesis / objetivo (ambos):** aclarar qué problema resolvemos, criterios de aceptación, restricciones y evidencia esperada. Separar hechos de hipótesis.
2. **Propuesta (Copilot):** revisar primero documentación, código y GitHub actuales; explicar el cambio, sus motivos, impacto y riesgos. Pedir aprobación del usuario para decisiones arquitectónicas o cambios de alcance.
3. **Action / implementación (Copilot):** cuando el cambio esté acordado, editar directamente el repositorio GitHub autorizado, preferiblemente en commits pequeños y enfocados. Reutilizar scripts existentes; no duplicar trabajo. No publicar secretos, PII ni respaldos privados.
4. **Sincronización (usuario):** si Copilot publicó remotamente, ejecutar `git pull --ff-only origin main` antes de trabajar en la copia local. Si existen cambios locales, detenerse y revisar antes de mezclar.
5. **Test / evidencia (usuario + Copilot):** Copilot prepara pruebas reproducibles y sintéticas; el usuario las ejecuta en su ThinkPad cuando el entorno real es necesario. El usuario comparte salida y exit code. Copilot inspecciona y diagnostica sin suponer éxito.
6. **Corrección (ambos):** si falla, formular hipótesis basada en la evidencia, corregir la causa, repetir solo las pruebas afectadas. No insistir con soluciones ya descartadas.
7. **Status / cierre (Copilot):** únicamente tras evidencia positiva, marcar `Validado`; registrar resultado, entorno, limitaciones, commit y siguiente HAS en este documento. Distinguir `Documentado`, `Implementado`, `Probado` y `Publicado`.
8. **Continuidad (ambos):** avanzar un HAS a la vez. No reabrir tareas validadas sin cambios que lo justifiquen; mantener futuras ideas separadas del objetivo actual.

### Reglas operativas

- Copilot **puede realizar cambios directamente en GitHub** cuando el usuario haya aprobado el alcance; debe informar el commit y verificar el resultado.
- Copilot **no puede afirmar que una prueba se ejecutó en el ThinkPad** si el usuario no ha proporcionado la evidencia.
- Nunca ejecutar `git add .` indiscriminadamente; comprobar diffs y no sobrescribir trabajo local no publicado.
- Los errores se documentan con su causa comprobada, no con conjeturas presentadas como hechos.
- Priorizar scripts completos y verificables cuando se soliciten; evitar fragmentos sucesivos que obliguen al usuario a reconstruirlos.
- Actualizar este HAS al cerrar hitos: **Hypothesis, Action, Test, Status, Evidence, Commit, NEXT**.

### Texto de arranque para un chat nuevo

> Estamos trabajando en el repositorio público `sesquivels/windows-bootstrap`. Lee primero `docs/hasUpdate.md` y los documentos que referencia; revisa GitHub para verificar el estado real. Conserva nuestro método Hypothesis → Action → Test → Status: propones cambios, yo apruebo decisiones, implementas en GitHub, yo ejecuto pruebas reales cuando corresponda, analizamos evidencia y actualizas HAS. No repitas pruebas validadas ni inventes resultados. Continúa desde el NEXT STEP registrado.
