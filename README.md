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
