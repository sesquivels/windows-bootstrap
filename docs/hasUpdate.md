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
- El fallo inicial `Cannot parse the JSON schema` se debió a URLs `$schema` alteradas. Se restauró `https://<scrubbed-url-domain>/draft/2020-12/schema%60 y se eliminó `$id`; se repitió la prueba satisfactoriamente. Los cambios se publicaron en el commit anterior.
- Esta evidencia cubre **cuatro casos sintéticos válidos y cuatro inválidos**, no una auditoría exhaustiva de seguridad ni una restauración real.
- El perfil PowerShell del repositorio coincidió previamente con el activo: SHA-256 `243239CF225C2937C1182252B2A19E81C19FD4238E0BB4197FB9483BDEC5DB27`.
- El EXE, catálogo cifrado operativo y restauración integral aún **no están implementados**.

## HAS: Hypothesis / Action / Status

| ID | Hypothesis | Action | Status |
|---|---|---|---|
| HAS-001 | Contratos documentales coherentes | Revisión cruzada de documentos | Documentado; revisión final pendiente |
| HAS-002 | Cuatro esquemas JSON aceptan datos válidos y rechazan inválidos | `tests/test-schemas.ps1`, 8 comprobaciones | **VALIDADO: 4 PASS, exit 0, publicado** |
| HAS-003 | Reutilizar paquetes por equipo sin duplicarlos | Crear perfiles `machines/` y validar referencias reales | **NEXT / No iniciado** |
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

## Política de trabajo

- Un paso verificable por vez; no repetir pruebas ya superadas si no cambió el componente.
- No confundir una prueba de esquema con recuperación funcional.
- Nunca publicar claves, respaldos, rutas personales completas ni PII en GitHub.
- Después de commits remotos, sincronizar local con `git pull --ff-only origin main` antes de editar.
- Actualizar este HAS con **Hypothesis, Action, Status, evidencia y NEXT** al cerrar cada hito.
