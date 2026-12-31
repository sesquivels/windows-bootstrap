# Windows Bootstrap - Arquitectura

**Estado:** Diseño aprobado en sus componentes principales; implementación de la aplicación y catálogo pendiente.  
**Base existente:** Windows Bootstrap PowerShell v0.5.3.  
**Primer caso de uso:** Lenovo ThinkPad T490.

## Propósito

Capturar y reconstruir un entorno Windows por equipo y fecha, con una consola interactiva independiente, respaldos privados verificables y módulos PowerShell reutilizables.

## Decisiones aprobadas

- Un único repositorio público `windows-bootstrap`, con `app/WindowsBootstrap/` para C#/.NET.
- Respaldo como directorio versionado con `manifest.json` y exportación ZIP.
- Perfiles separados para ThinkPad, ThinkCentre y SteamPC, reutilizando los manifiestos `packages/`.
- GitHub: código, Releases y **catálogo de descubrimiento cifrado**, accesible antes de configurar OneDrive.
- OneDrive DOM: respaldos privados en `C:\mnt\oneDrive\DOM\Backups\WindowsBootstrap` como ubicación habitual, pero la restauración no presupone esa ruta local.
- Dashlane: custodia manual de la contraseña de recuperación; sin integración API.
- OpenBao: explícitamente fuera de alcance.
- Ante conflicto: verificar hashes, respaldar destino y pedir confirmación antes de sustituir.
- No formatear el ThinkPad hasta validar recuperación integral.

## Componentes

| Componente | Responsabilidad | Estado |
|---|---|---|
| `app/WindowsBootstrap/` | Menús, descubrimiento remoto, descifrado, selección y coordinación | Pendiente |
| `bootstrap.ps1` | Orquestación PowerShell existente | v0.5.3 |
| `scripts/` | Instalación, diagnóstico, respaldo y restauración | Parcial |
| `packages/` | Manifiestos compartidos de aplicaciones | Existente |
| `machines/` | Selecciones y exclusiones por equipo | Pendiente |
| `profiles/`, `config/`, `drivers/` | Configuraciones y perfiles existentes | Existente |
| `schemas/` | Contratos de máquinas, respaldos, catálogo y estado | Pendiente |
| OneDrive DOM | Snapshots privados y catálogo local | Destino aprobado |
| GitHub público | Distribución y catálogo remoto cifrado | Catálogo pendiente |
| Dashlane | Custodia de clave consultada por usuario | Aprobado |

## Principios

1. La consola C# coordina; PowerShell conserva la lógica de instalación.
2. Previsualizar antes de modificar el equipo.
3. Snapshots inmutables con hashes y formato versionado.
4. Separar estado de ejecución reanudable del snapshot inmutable.
5. Un respaldo debe preservar las decisiones de paquetes de su fecha.
6. GitHub permite descubrir respaldos sin OneDrive; no garantiza acceso a su contenido.
7. ZIP permite recuperación alternativa sin catálogo remoto.
8. No publicar información personal identificable, contraseñas, tokens ni claves en GitHub.
9. Las autenticaciones, licencias, controladores y reinicios se presentan como pasos explícitos.
10. Validar contenido importado y no ejecutar scripts no confiables de respaldos externos.

## Flujos

**Respaldar:** identificar equipo → capturar inventario y configuraciones permitidas → crear snapshot en OneDrive DOM → verificar hashes → actualizar catálogo local → cifrar catálogo → publicar en GitHub con autorización segura. La publicación puede quedar pendiente sin invalidar el snapshot.

**Restaurar:** descargar EXE → consultar GitHub → solicitar clave custodiada en Dashlane → descifrar catálogo → seleccionar equipo y respaldo → configurar acceso a OneDrive o abrir ZIP → verificar → presentar plan → ejecutar y reanudar → validar resultado.

## Estado real y límites

- La aplicación C# y el catálogo remoto aún no están implementados.
- `backup-development.ps1` no es todavía un snapshot universal.
- `setup-terminal.ps1` puede requerir inicialización previa de Windows Terminal y perfil PowerShell 7.
- OneDrive puede instalarse en una ruta distinta a `C:\mnt` después del formateo; se debe localizar o seleccionar la carpeta, no asumirla.
- No se respaldan archivos personales generales; ciertas licencias e instalaciones requieren intervención manual.
- Cifrar el catálogo no cifra automáticamente los ZIP privados.
- Están pendientes: contrato criptográfico, autorización de publicación GitHub, rotación de claves, autenticidad/antirretroceso, política de ZIP, manejo de reinicios y validación final.

## Referencias de diseño

- `docs/security-and-key-recovery.md`: decisiones de seguridad, custodio y flujos de descubrimiento.
- `docs/user-experience.md`: interacción del usuario.
- `docs/data-dictionary.md`: entidades y campos.
- `docs/backup-format.md`: formato de snapshot.
- `docs/recovery-workflow.md`: secuencia de recuperación.
- `docs/acceptance-criteria.md`: validación del producto.

## Regla de desarrollo

Primero cerrar documentación y contratos JSON; después desarrollar C# e integrar módulos existentes; finalmente probar una restauración integral controlada antes de formatear.
