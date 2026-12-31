# Windows Bootstrap - Seguridad del catálogo y recuperación de claves

**Estado:** Decisiones de producto aprobadas; implementación pendiente.

## Alcance

El repositorio GitHub es público. Su catálogo de descubrimiento debe publicarse cifrado y no contener información personal identificable en claro. Los respaldos reales se almacenan de forma privada en OneDrive DOM, bajo `C:\mnt\oneDrive\DOM\Backups\WindowsBootstrap`, sin modificar los respaldos históricos de `PowerShellProfile`.

## Componentes

- **GitHub público:** código, Releases y catálogo remoto cifrado. No contiene respaldos reales ni secretos de descifrado.
- **OneDrive DOM:** snapshots privados, manifiestos y exportaciones ZIP; catálogo local como referencia de los respaldos creados.
- **WindowsBootstrap.exe:** consola interactiva .NET; descarga, descifra, presenta y coordina respaldos y restauraciones.
- **Dashlane:** custodia elegida de la contraseña o clave de recuperación, consultada manualmente por el usuario. No se integra mediante API con la aplicación.
- **PowerShell:** motor existente de instalación y configuración.
- **ZIP:** entrada alternativa para restauración sin catálogo remoto.

**Fuera de alcance:** OpenBao, incorporación de tokens permanentes al EXE, publicación de secretos o datos personales en GitHub.

## Flujo de respaldo acordado

1. Identificar el equipo y su perfil.
2. Generar snapshot privado en OneDrive DOM.
3. Verificar estructura y hashes; registrar resultado y errores.
4. Actualizar el catálogo local.
5. Cifrar el catálogo para publicación.
6. Publicar el catálogo cifrado en GitHub mediante autorización explícita y segura; si falla, conservar el respaldo y marcar publicación pendiente.

La sincronización de OneDrive y la publicación de GitHub son estados distintos: un archivo creado localmente no se considera automáticamente disponible en la nube.

## Flujo de restauración acordado

1. Descargar el ejecutable desde GitHub Releases en Windows recién instalado.
2. Seleccionar Restaurar.
3. Descargar catálogo cifrado desde GitHub público, sin exigir OneDrive configurado.
4. Solicitar la contraseña de recuperación; el usuario puede consultarla en Dashlane.
5. Descifrar y validar el catálogo.
6. Presentar respaldos disponibles por equipo y fecha.
7. Elegir respaldo y localizar su contenido privado en OneDrive, cuya ruta puede ser distinta a `C:\mnt` en una instalación nueva; o abrir un ZIP.
8. Verificar el contenido, mostrar plan, pedir autorizaciones y ejecutar la restauración reanudable.

La existencia de una entrada remota no prueba que el respaldo sea accesible ni que haya terminado de sincronizarse.

## Reglas de seguridad

1. Base64 no es cifrado. Se requiere cifrado autenticado con algoritmos estándar, nunca criptografía propia.
2. La clave no se incluye en GitHub, en scripts, en manifiestos ni en el binario público.
3. Usar identificadores opacos y minimizar los metadatos publicados, incluso dentro del catálogo cifrado.
4. Nunca publicar rutas locales completas, nombres de usuario, correos, tokens, claves SSH ni archivos respaldados.
5. La aplicación no registra contraseñas, claves derivadas ni contenido descifrado en logs.
6. La clave debe poder recuperarse sin depender del ThinkPad; Dashlane es el custodio principal. Se recomienda copia de emergencia offline separada.
7. Autenticar el contenido cifrado y definir protección frente a sustitución o reversión a versiones antiguas del catálogo.
8. No confiar automáticamente en rutas, scripts ni instrucciones contenidas en un ZIP importado.
9. Ante conflicto de archivos: comparar hashes, respaldar el destino actual, verificar el respaldo y solicitar confirmación antes de reemplazar.
10. El cifrado del catálogo no implica cifrado de los ZIP; la política de cifrado de snapshots privados se decidirá por separado.

## Contrato criptográfico por especificar antes del código

- Algoritmo de cifrado autenticado y formato de envoltorio versionado.
- Derivación de clave desde contraseña, parámetros, salt y nonce.
- Reglas de autenticidad y antirretroceso del catálogo.
- Rotación de contraseña, compatibilidad con catálogos anteriores y recuperación ante pérdida.
- Autorización temporal para publicar en GitHub, manejo de errores y resolución de concurrencia.
- Política de respaldo offline de emergencia y prueba de recuperación.

Ninguno de estos puntos debe implementarse por suposición; deben cerrarse en los contratos y criterios de aceptación.
