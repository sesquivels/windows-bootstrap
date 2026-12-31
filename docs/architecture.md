# Windows Bootstrap - Arquitectura

**Estado:** Diseño aprobado en componentes principales; aplicación C# y recuperación integral pendientes.  
**Base:** PowerShell v0.5.3. **Primer caso:** ThinkPad T490.

## Propósito y alcance

Capturar y reconstruir un entorno Windows con una consola interactiva C#/.NET autocontenida, reutilizando los scripts PowerShell y los manifiestos de aplicaciones existentes. **La primera versión completa se centra exclusivamente en ThinkPad T490.** ThinkCentre y SteamPC se incorporarán posteriormente mediante perfiles, sin duplicar el motor.

## Decisiones

- Repositorio único público `windows-bootstrap`, app en `app/WindowsBootstrap/`.
- `packages/essential.json`, `development.json` y `optional.json` son grupos compartidos, no instaladores por equipo.
- `machines/thinkpad-t490.json` define valores **predeterminados** E + D + O y conjuntos de configuración, no una selección obligatoria.
- En cada operación el usuario puede alternar **E**, **D**, **O** con el teclado; **Enter** confirma y **Esc** cancela. Ninguna selección temporal modifica el perfil persistente.
- La selección efectiva, y no solamente los valores predeterminados, se conserva en el `manifest.json` del snapshot. La restauración utiliza la selección congelada del respaldo y presenta un plan antes de actuar.
- La selección de **categorías de aplicaciones** es distinta de la selección de **configuraciones que respaldar** (perfil PowerShell, Terminal, fuentes, etc.).
- Snapshot privado inmutable, `manifest.json`, hashes y ZIP alternativo.
- GitHub público: Releases y catálogo de descubrimiento **cifrado**, sin PII en claro.
- OneDrive DOM: respaldos privados, ubicación habitual `C:\mnt\oneDrive\DOM\Backups\WindowsBootstrap`, sin exigir esa ruta en Windows recién instalado.
- Dashlane custodia manualmente la clave; no hay integración API. OpenBao fuera de alcance.
- Conflictos: verificar hash, respaldar destino y pedir autorización antes de sustituir.
- **No formatear** ThinkPad hasta validar restauración integral.

## Componentes

| Componente | Responsabilidad | Estado |
|---|---|---|
| `app/WindowsBootstrap/` | Consola, selector E/D/O, descubrimiento y coordinación | Pendiente |
| `bootstrap.ps1` y `scripts/` | Instalación, diagnóstico, respaldo y restauración | Parcial, base existente |
| `packages/` | Grupos WinGet compartidos | Existente |
| `machines/` | Valores predeterminados por equipo | ThinkPad inicial creado y probado; otros diferidos |
| `schemas/` | Contratos de máquina, snapshot, catálogo y ejecución | HAS-002 validado en pruebas sintéticas |
| `profiles/`, `config/`, `drivers/` | Configuraciones y perfiles existentes | Existente |
| OneDrive DOM | Snapshots y catálogo local privados | Destino aprobado |
| GitHub | Código, EXE y catálogo remoto cifrado | Catálogo pendiente |

## Principios y flujos

1. C# coordina y PowerShell ejecuta; evitar duplicación.
2. Los perfiles ofrecen valores iniciales; la decisión final es del usuario en cada operación.
3. No guardar automáticamente selecciones temporales como preferencias persistentes.
4. El manifiesto congela grupos y paquetes efectivos para la operación.
5. Separar estado de ejecución reanudable del snapshot inmutable.
6. El catálogo remoto permite descubrir respaldos sin OneDrive; no garantiza disponibilidad del contenido.
7. ZIP permite restauración alternativa sin GitHub.
8. Nunca publicar claves, tokens, rutas personales o respaldos en GitHub.
9. Validar contenido importado y no ejecutar código arbitrario de ZIP.

**Respaldo:** elegir ThinkPad → seleccionar E/D/O → seleccionar configuraciones → confirmar → capturar → verificar → guardar en OneDrive DOM → actualizar catálogo local → cifrar y publicar catálogo remoto con autorización.

**Restauración:** descargar EXE → descifrar catálogo remoto con clave consultada en Dashlane o abrir ZIP → localizar respaldo privado → verificar → mostrar grupos congelados y plan → confirmar → instalar/restaurar/reanudar → validar.

## Riesgos pendientes

- Aplicación C# y selector interactivo todavía no implementados.
- `backup-development.ps1` no equivale a un snapshot universal.
- Inicialización limpia de Windows Terminal (`settings.json`, pwsh) pendiente.
- Contrato criptográfico, autorización GitHub, cifrado opcional de ZIP y recuperación tras reinicios pendientes.
- No confundir perfil JSON validado con restauración completa probada.

## Referencias

`docs/user-experience.md`, `docs/hasUpdate.md`, `docs/data-dictionary.md`, `docs/backup-format.md`, `docs/recovery-workflow.md`, `docs/security-and-key-recovery.md`, `docs/acceptance-criteria.md`.

**Regla:** documentación → contratos → implementación → evidencia real → estado HAS.
