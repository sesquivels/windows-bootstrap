# Windows Bootstrap v0.5.3
## PowerShell Profile y Oh My Posh: validación técnica

**Módulo:** `scripts/setup-powershell.ps1`  
**Etapa:** 5.4  
**Estado:** Pruebas positivas y negativas completadas  
**Política:** Repeat & Validate

### 1. Objetivo

Restaurar de forma reproducible la configuración de PowerShell 7 y Oh My Posh, preservando las configuraciones existentes mediante respaldos verificados.

Componentes administrados:

- `Microsoft.PowerShell_profile.ps1`
- `ohmyposh-theme.txt`
- `dracula.omp.json`

### 2. Comportamiento del módulo

El módulo implementa:

- Simulación predeterminada.
- Instalación mediante `-Install` y confirmación.
- Pruebas aisladas mediante `-TestMode` y `-TestRoot`.
- Validación de sintaxis del perfil.
- Validación del JSON del tema.
- Comparación de archivos mediante SHA-256.
- Respaldos de configuraciones diferentes.
- Verificación de respaldos antes de reemplazar archivos.
- Validación posterior a la instalación.
- Idempotencia.

### 3. Pruebas positivas

Las pruebas se realizaron utilizando PowerShell 7 y Windows PowerShell 5.1.

**Resultados confirmados:**

| Prueba | Resultado |
|---|---|
| Diagnóstico inicial | Aprobado |
| Instalación aislada | Exit 0 |
| Repetición e idempotencia | Exit 0 |
| Integridad SHA-256 de los tres componentes | Aprobada |
| Creación de respaldos | Aprobada |
| Integridad SHA-256 de los respaldos | Aprobada |

Los tres componentes restaurados coincidieron con sus archivos fuente.

Los respaldos conservaron el contenido original de las configuraciones sintéticas.

### 4. Pruebas negativas

**4.1. JSON inválido**

Se utilizó una copia temporal del repositorio con un archivo JSON malformado.

Resultados:

- JSON rechazado.
- Exit Code 1.
- No se creó el directorio de destino.

**Resultado: aprobado.**

**4.2. JSON inválido con destinos existentes**

Se prepararon tres configuraciones sintéticas y se registraron sus hashes SHA-256.

Después de ejecutar el instalador:

- Exit Code 1.
- Los tres archivos permanecieron presentes.
- Los tres hashes SHA-256 permanecieron idénticos.

**Resultado: aprobado.**

**4.3. Fallo de respaldos**

Se creó un archivo llamado `Backups` para provocar un conflicto con el directorio de respaldos esperado.

Resultados:

- Error durante la operación de respaldo.
- Exit Code 1.
- Ningún componente fue reemplazado.
- Los cuatro archivos comprobados conservaron sus hashes SHA-256.

**Resultado: aprobado.**

### 5. Garantías verificadas

Las pruebas realizadas demuestran que:

1. El módulo rechaza un JSON inválido antes de instalar.
2. Los archivos existentes permanecen intactos ante el error de validación probado.
3. Los respaldos se verifican mediante SHA-256.
4. El fallo de respaldo probado impide reemplazar los componentes.
5. Una segunda ejecución reconoce los componentes correctamente instalados.
6. Los tres archivos restaurados coinciden con sus fuentes.

Estas garantías corresponden a los escenarios efectivamente probados y no implican atomicidad completa de la instalación.

### 6. Limitación conocida: ausencia de rollback automático

**Estado:** Limitación aceptada para v0.5.3.

El módulo no implementa reversión automática completa cuando una operación de instalación falla después de haber reemplazado uno o más componentes.

Por ejemplo, si la primera copia termina correctamente y una copia posterior falla, la instalación podría quedar parcialmente completada.

Los respaldos permiten conservar versiones anteriores de los archivos, pero no constituyen por sí mismos un mecanismo de reversión automática.

**Consecuencias:**

- Una instalación interrumpida puede dejar componentes en estados diferentes.
- La recuperación puede requerir restauración manual.
- Una nueva ejecución puede completar componentes pendientes, siempre que se haya resuelto la causa del fallo.

**Decisión para v0.5.3:**

No incorporar rollback automático en esta versión.

Motivos:

- Evitar cambios estructurales antes de la regresión final.
- Mantener el comportamiento ya validado.
- Reservar la implementación transaccional para una versión posterior.
- Diseñar pruebas específicas para fallos parciales y recuperación.

### 7. Trabajo futuro

Evaluar para una versión posterior:

- Reversión automática ante fallos parciales.
- Restauración de componentes desde respaldos verificados.
- Pruebas de fallos durante la segunda y tercera copia.
- Validación del estado final después de una recuperación.

### 8. Estado de la etapa 5.4

**Pruebas positivas:** completadas.  
**Pruebas negativas planificadas:** completadas.  
**Limitación de rollback:** documentada.  
**Modificaciones adicionales al módulo:** no requeridas para cerrar esta etapa.

### 9. Próximos pasos

**Etapa 5.5: regresión final**

- Validar sintaxis de todos los módulos.
- Ejecutar simulaciones completas en PowerShell 5.1 y 7.
- Comprobar códigos de salida.
- Revisar dependencias y orden de ejecución.
- Verificar aislamiento de las pruebas.
- Revisar el comportamiento de `-Install`.
- Inspeccionar rutas y posibles datos sensibles.

**Etapa 5.6: publicación**

- Actualizar la versión.
- Actualizar README.
- Incorporar la documentación técnica.
- Revisar diferencias y estado de Git.
- Comprobar ausencia de secretos.
- Realizar commit y push a `main`.

**Restricción:** no formatear el ThinkPad hasta completar y validar el proyecto.