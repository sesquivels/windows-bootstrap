# Windows Bootstrap - Arquitectura

**Estado:** Diseño propuesto para etapa 6; no implementado íntegramente.  
**Base existente:** Windows Bootstrap PowerShell v0.5.3.  
**Primer caso de uso:** Lenovo ThinkPad T490.

## 1. Propósito

Capturar y reconstruir un entorno Windows por equipo y fecha, con una aplicación interactiva descargable, respaldos privados verificables y módulos de instalación reutilizables.

## 2. Decisiones aprobadas

- Una sola base de código: repositorio `windows-bootstrap`.
- Interfaz: consola interactiva C#/.NET, distribuida como ejecutable Windows independiente.
- Copias: directorio versionado con `manifest.json` y exportación ZIP.
- Perfiles separados para ThinkPad, ThinkCentre y SteamPC; paquetes compartidos cuando corresponda.
- GitHub: código, esquemas, perfiles no sensibles, catálogo sin secretos y ejecutables mediante Releases.
- OneDrive DOM: respaldos privados; ruta ya acordada `C:\mnt\oneDrive\DOM\Backups\PowerShellProfile` para el trabajo existente. La migración a una raíz más general requiere una decisión explícita.
- No formatear el ThinkPad hasta validar la recuperación completa.
- No almacenar contraseñas, tokens ni claves privadas en GitHub.

## 3. Componentes y responsabilidades

| Componente | Responsabilidad | Estado |
|---|---|---|
| `app/WindowsBootstrap/` | Menús, selección de máquina/respaldo, progreso y reanudación | Por desarrollar |
| `bootstrap.ps1` | Orquestar instalación por categorías y módulos | Existente v0.5.3 |
| `scripts/` | Detección, instalación, respaldo y restauración | Parcialmente existente |
| `packages/` | Manifiestos WinGet compartidos | Existente; cambios de etapa 6 |
| `machines/` | Declarar paquetes, ajustes y exclusiones por equipo | Por definir |
| `profiles/`, `config/`, `drivers/` | Plantillas y perfiles específicos | Existente |
| `schemas/` | Validación formal de contratos JSON | Por definir |
| `docs/` | Contratos, procedimientos y decisiones | En elaboración |
| OneDrive | Almacenar respaldos y ZIP privados | En uso |
| GitHub | Distribuir versiones de aplicación y código | En uso |

## 4. Principios

1. La app es la interfaz; PowerShell sigue siendo el motor. No duplicar la lógica existente.
2. Simulación o previsualización antes de modificar el equipo.
3. El respaldo es inmutable: no sobrescribir una captura previa.
4. Restauración reproducible: cada respaldo fija su selección de paquetes y versiones de esquema.
5. Operaciones reanudables después de errores y reinicios; registrar estado separado del respaldo inmutable.
6. El catálogo remoto es auxiliar; un ZIP debe poder recuperarse sin GitHub.
7. Las operaciones manuales (autenticación, licencias, OneDrive, drivers) son pasos explícitos, no fallos silenciosos.
8. Comprobar hashes y estructura antes de restaurar; no ejecutar scripts incluidos en ZIP no confiables.

## 5. Flujo de alto nivel

**Respaldo:** detectar equipo → elegir perfil → inventariar → capturar configuraciones permitidas → calcular hashes → crear manifest → guardar snapshot → exportar ZIP opcional → comprobar sincronización por separado → publicar solo metadatos seguros si se autoriza.

**Restauración:** descargar EXE → elegir equipo y snapshot/ZIP → verificar integridad y compatibilidad → mostrar plan → instalar prerrequisitos → instalar paquetes → preparar cuentas y rutas → restaurar configuraciones → reanudar tras reinicios → validar experiencia final.

## 6. Estado real y riesgos conocidos

- `setup-terminal.ps1` necesita que existan `settings.json` y el perfil pwsh; la primera ejecución limpia aún requiere solución.
- `setup-onedrive.ps1` valida y prepara rutas, pero no inicia sesión ni mueve datos; la dependencia deliberada de OneDrive para restaurar PowerShell/ColorScripts permanece.
- `setup-powershell.ps1` respalda sustituciones en `%LOCALAPPDATA%`, distinto de la copia de desarrollo en OneDrive DOM.
- `backup-development.ps1` conserva configuraciones y hashes, pero aún no constituye el formato universal de snapshot.
- No hay todavía un motor de reanudación, un catálogo operativo ni un EXE publicado.
- El respaldo de archivos personales queda fuera de alcance por decisión del usuario; Trilium sincroniza con un servidor en Kubernetes; VMware y MobaXterm Professional son manuales.

## 7. Límites y decisiones abiertas

- Ubicación definitiva de snapshots generales sin alterar la ruta histórica PowerShellProfile.
- Cómo actualizar el índice GitHub: autenticación opcional, permisos y operación offline.
- Política de secretos y cifrado de ZIP privados.
- Versionado exacto de paquetes y tratamiento de software discontinuado.
- Primer arranque de Windows Terminal, reinicios y retorno a la app.
- Políticas de conflicto al restaurar archivos existentes.

## 8. Regla de desarrollo

Primero aprobar UX, diccionario y esquemas; después implementar la app y adaptar módulos; finalmente una prueba integral de recuperación en entorno controlado.
