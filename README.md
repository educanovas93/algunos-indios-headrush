# Algunos Indios HeadRush Manager

Inspector local de solo lectura para Prime grande con Remote activo en una LAN de confianza. Windows PowerShell 5.1 y curl.exe permiten usar el mismo analizador en directo y con archivos sin instalar paquetes. Desde la raíz, ejecutar en PowerShell (RemoteSigned solo para el proceso).

~~~powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\Prime.ps1
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\Prime.ps1 "$HOME\Desktop\patch.json" "$HOME\Desktop\HeadRush_Blocks.json"
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\Tests.ps1
~~~

La API interna puede cambiar. Se comprobó 5.2.0.2a405ee. El cliente usa GET en /api/v1 con destino local fijo, sin proxy ni redirecciones. Si falla mDNS, comprobar Remote y la red local. HTTP no autentica el equipo.

1. object-properties/Evil/Gui identifica modelo y versión.
2. object-properties/Evil/API/Blocks entrega ModuleTypes.
3. subtree/Evil/Engine/Patch entrega value y meta por ruta. Chain.ModuleType1..14 indexan el catálogo desde cero. On por sí solo no indica presencia. Routing indexa strings.
4. object-properties/Evil/Engine/Patch/Rig confirma PresetName al terminar. No es una captura atómica.

Convert-ParameterValue acepta meta.properties del campo y un número. Devuelve valor físico continuo o, con -ToApi, comprueba rango y grid desde minimum antes de normalizar. Sin normalizeAlgo usa interpolación lineal para los campos estudiados. Con 6 usa mínimo por (máximo/mínimo) elevado al valor API e inversa logarítmica. Se contrastaron puntos de entrada vocal, no toda la curva. No aplicar a otros campos sin verificar. Se rechazan algoritmos explícitos distintos de 6, incluido Time de AIR Reverb (10).

## Referencias y próximos pasos

Implementación propia sin código externo. De [Core Toolkit](https://github.com/venyavekk-dev/headrush-core-toolkit) (MIT) interesa contrastar catálogo y escenas. [HeadRush MCP](https://github.com/Haervwe/headrush-mcp) (MIT, Flex Prime) sirve de referencia para separar permisos y verificar lecturas. [RushLink](https://github.com/Rush-Link/RushLink-App) (MIT) queda para una posible interfaz. [Prime Controller](https://github.com/kokizzu/headrushprimectrl) documenta lecturas con esta versión en Prime grande y previsualización de escenas. Sin licencia identificada, no copiar. [Rigsmith](https://github.com/Gavinboley/rigsmith) (PolyForm Noncommercial) queda fuera del código, como referencia de reamping.

Ver [reglas de operación](AGENTS.md). En vivo se consulta object-properties/Evil/Engine/FootSwitch para cruzar ocho pulsadores y hasta dos estados de escena con los 14 modelos. Los modos 0/1/2 se interpretan como mantener/activar/desactivar según [las notas de API](https://github.com/Haervwe/headrush-mcp/blob/main/docs/api.md), sin disparar escenas. El resumen no cubre MIDI, rutas ni pedales de expresión. Pendiente verificar salidas y exportación restaurable. Después, comparación y restauración antes de plantear edición, perfiles en lote o MCP.

## Comparación y recuperación local

Compare.ps1 recibe dos carpetas privadas con SHA256.txt. Primero la referencia, después la más reciente. Comprueba los hashes declarados, identidad, firmware, nombre y lecturas de control. Compara Patch completo, incluidos metadatos y objetos inactivos, y FootSwitch cuando existe en ambas. Las listas se comparan como una unidad. Las rutas escapan / como ~1 y ~ como ~0. El manifiesto detecta corrupción accidental, no autentica el origen.

~~~powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\Compare.ps1 .\backups\base .\backups\actual -RecoverLocal
~~~

Sin -RecoverLocal solo compara. Con esa opción reconstruye los archivos verificados de la referencia en una carpeta nueva bajo backups y vuelve a comprobarlos. Para ensayos en memoria, cargar con dot sourcing y pasar dos objetos JSON a Undo-LocalChanges en orden actual, referencia. Devuelve una copia con los valores anteriores, rechaza cambios estructurales y comprueba el resultado. No hay transporte de escritura ni importación de estos JSON en la Prime.

En firmware 5.2.0.2a405ee, GET /api/v1/object-meta/Evil/API/FileAccess solo anunció ls (lista de cadenas). No invocar métodos POST. [RushLink](https://github.com/Rush-Link/RushLink-App/blob/HEAD/src/pages/library-backup.tsx) también distingue el índice de archivos del contenido del rig cargado. [HeadRush](https://support.headrushfx.com/en/support/solutions/articles/69000835659-headrush-prime-and-core-new-ways-to-back-up-your-unit) describe Dropbox y almacenamiento externo. No se ha verificado por WiFi una copia completa recuperable. Mantener el requisito de USB Transfer previo a escritura.

## 0.4.0 · Ensayo virtual

Preview.ps1 opera exclusivamente sobre archivos. Recibe una carpeta de captura verificada y un plan JSON privado con Source, Target, Hashes (nombres de archivo a SHA-256), RemoveSlots, ReleaseScenes, ReleaseToggle, CurrentMix y TargetMix en porcentaje. Ejecutar con PowerShell y los argumentos -Capture y -PlanFile. El plan debe proceder de una revisión humana de la cadena y las escenas. Solo se admite el diseño Dual estudiado, con AIR Reverb 2 en posición 5, AIR Reverb en 14, seis bloques vocales apagados, dos escenas vocales y un toggle del doblador. Objetivos admitidos de 0, 5 o 6 %.

Cada ejecución crea backups/preview-UUID/preview.json con referencias, modelo original, candidato, diferencias y verificación de reversión. Un array Block vacío representa un hueco liberado y Assignment vacío un pulsador liberado. Las asignaciones son resúmenes lógicos. Se compara el modelo tras releerlo. No representa el sistema de archivos de la Prime, el comportamiento DSP ni un rig importable. No se toca la entrada vocal. Mantener planes y capturas fuera de Git.

### Antes de plantear escritura

GET object-meta/Evil/API/Rigs en la Prime estudiada anuncia loadRig, loadRigConfirm, saveRig y saveRigAs. Este último declara cadena y entero con retorno booleano. loadRigConfirm declara dos cadenas. No se ha comprobado el significado de sus argumentos ni la persistencia. No asumir el valor del segundo argumento ni usar dirty como única garantía. Revisar [notas comunitarias](https://github.com/Haervwe/headrush-mcp/blob/main/docs/api.md).

Exigir respaldo completo por USB Transfer y recuperación validada, permiso expreso y monitor bajo. Releer identidad, firmware, nombre, lista AllRigNames, cadena, escenas y salidas inmediatamente antes de actuar. Detener ante cambios, diálogos o colisiones. Confirmar copia independiente y fin de carga antes de editar. Verificar por lectura cada etapa incluyendo el original. No reintentar guardados ni descartar cambios automáticamente. La versión actual carece de transporte de escritura.
