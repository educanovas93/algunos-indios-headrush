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

## Algunos Indios · Sonidos para directo

La setlist **Algunos Indios - Directo AI** contiene 23 copias independientes y 32 escenas de sección verificadas por lectura en la Prime. En modo Setlist, selecciona el nombre y usa Song para avanzar por el orden del concierto. [Guía de HeadRush Prime](https://cdn.inmusicbrands.com/Software/SGEE/HeadRush%20Prime%20-%20User%20Guide%20-%20v4.1.0.pdf#page=31)

La lista sigue el orden acordado para el ensayo. «Demons / Radioactive» son dos rigs consecutivos para poder cambiar de canción sin cambiar la cadena de voz dentro del mismo rig. La **Jazzmaster** es el punto de partida para The Strokes y Arctic Monkeys. La **Telecaster** cubre el resto del repertorio, con la Jazzmaster como segunda opción para el fuzz y los limpios. La Tokai queda como opción para probar más cuerpo con humbuckers.

Las referencias identifican equipos o técnicas cuando hay documentación. Las cadenas son adaptaciones con modelos de HeadRush y las escenas responden al arreglo de directo. El balance toma como punto de partida las ganancias y las salidas de cada rig base. Los cambios de escena y el nivel percibido necesitan una prueba con la banda a volumen de escenario.

| # | Canción | Voz | Guitarra y cambios de sección | Rig guardado y escenas |
| --- | --- | --- | --- | --- |
| 1 | Lonely Boy | Base vocal del rig existente. | Riff con el Wham del S-Bend en FS8 y el Tape Echo existente, con ajuste de drive. [Auerbach en Guitar World](https://www.guitarworld.com/features/dan-auerbach-5-black-keys-tracks) | `Lonely Boy - AI` |
| 2 | Under the Bridge | Compresión suave y ambiente corto. | Solo voz en este arreglo. | `Under the Bridge - AI` |
| 3 | Best of You | Voz centrada, con ambiente bajo. | Base y estribillo con más saturación y medios para la parte de Grohl. [Grohl y Shiflett sobre su equipo](https://www.premierguitar.com/podcast/shred-with-shifty/foo-fighters-tones-like-these) | `Best of You - AI` · FS1 BASE · FS4 ESTRIB |
| 4 | Like a Stone | Cadena vocal existente. | Ritmo y solo con Whammy y Tape Echo del rig de partida, con realce de nivel. [Equipo de Morello](https://neuraldsp.com/articles/tom-morello-pedalboard-and-amp-settings) | `Like a Stone - AI` · FS4 RITMO · FS8 SOLO +3 |
| 5 | Demons | Ambiente vocal más abierto. | Base y estribillo, con drive moderado para acompañar. [Dan Reynolds sobre Demons](https://www.grammy.com/news/imagine-dragons-songs-stories-believer-radioactive-thunder-enemy-mercury-act-1-2-new-album-2022-dan-reynolds-interview/) | `Demons - AI` · FS3 BASE · FS6 ESTRIB |
| 6 | Radioactive | Voz centrada con ambiente. | Base e impacto con fuzz de octava como adaptación de la textura de producción. [Historia de la grabación](https://www.grammy.com/news/the-making-of-imagine-dragons-radioactive/) | `Radioactive - AI` · FS3 BASE · FS6 IMPACTO |
| 7 | Do I Wanna Know? | Octavas en FS6 y control vocal del rig de partida. | Riff grave y opción de fuzz redondo. [Equipo y producción de AM](https://www.nme.com/photos/the-ultimate-guide-to-arctic-monkeys-am-1428086) | `Do I Wanna Know? - AI` · FS1 RIFF · FS3 FUZZ |
| 8 | Los perros | Presencia para el fraseo, con ambiente bajo. | Base y realce de drive para estribillos. [Entrevista sobre Cowboys de la A3](https://es.rollingstone.com/a-un-lado-de-la-carretera-junto-a-arde-bogota/) | `Los perros - AI` · FS3 BASE · FS6 PUNCH |
| 9 | Marisol | Voz con ambiente corto para mantener el ataque. | Base y escena de más drive para estribillos. [Entrevista a Sexy Zebras](https://naufraghost.com/entrevista-con-sexy-zebras-evolucion-en-la-calle-liberacion) | `Marisol - AI` · FS3 BASE · FS6 PUNCH |
| 10 | Feeling Good | Voz principal y megáfono con filtro de banda y saturación en FS7. | Canal de guitarra disponible. [Abbey Road sobre Origin of Symmetry](https://www.abbeyroad.com/news/20-years-of-muses-origin-of-symmetry-the-story-behind-the-record-3012), [megáfono en directo](https://skopemag.com/2010/02/28/muse-brings-colossal-sounds-to-gwinnett-arena) | `Feeling Good - AI` |
| 11 | Dani California | Voz principal con ambiente discreto. | Base y fuzz tipo Big Muff con realce para el solo final. [Equipo y técnica de Frusciante](https://www.groundguitar.com/tone-breakdown/john-frusciantes-gear-on-stadium-arcadium-guitars-amps-pedals-and-effects-explained/) | `Dani California - AI` · FS3 BASE · FS6 SOLO |
| 12 | Matanza en el Hotel | EQ para abrir espacio al riff. | Guitarra con medios definidos y drive para el riff principal. [Ficha de Matanza en el Hotel](https://music.apple.com/us/album/matanza-en-el-hotel-single/1766497544) | `Matanza en el Hotel - AI` |
| 13 | R U Mine? | Octavas en FS6 y control vocal del rig de partida. | Riff y fuzz para la parte de Turner. [Producción y amplis de AM](https://www.nme.com/photos/the-ultimate-guide-to-arctic-monkeys-am-1428086) | `R U Mine? - AI` · FS1 RIFF · FS4 FUZZ |
| 14 | Reptilia | Ruta vocal The Brokes con ampli, pantalla pequeña y repetición corta y sutil. | Combo americano y overdrive con Jazzmaster para rítmica y riff del estribillo. [Gordon Raphael sobre The Strokes](https://insider.dbsinstitute.ac.uk/gordon-raphael-the-inside-story-on-producing-the-strokes) | `Reptilia - AI` |
| 15 | Can't Stop | Voz compacta con ambiente corto. | Solo voz en este arreglo. | `Can't Stop - AI` |
| 16 | Lapsus | Voz al frente. | Base y distorsión para frases y estribillos. [Ultraligera sobre el sonido de Lapsus](https://los40.com/2026/02/27/ultraligera-estrena-lapsus-su-primer-single-de-su-nueva-etapa-queremos-algo-autentico-no-un-rock-descafeinado/) | `Lapsus - AI` · FS3 BASE · FS6 PUNCH |
| 17 | Arabella | Octavas en FS5 y control vocal del rig de partida. | Riff y solo con realce, preparados para cuando se toque con dos guitarras. | `Arabella - AI` · FS1 RIFF · FS3 SOLO |
| 18 | Bailaremos | Voz al frente. | Ritmo y solo con realce de volumen posterior al ampli. [Créditos de Sexy Zebras](https://www.qobuz.com/es-es/album/calle-liberacion-sexy-zebras/hpfscwlqkc4ob) | `Bailaremos - AI` · FS3 RITMO · FS6 SOLO |
| 19 | The Pretender | Voz con ambiente discreto. | Calma y estribillo con distorsión para la parte de Grohl. [Grohl y Shiflett sobre su equipo](https://www.premierguitar.com/podcast/shred-with-shifty/foo-fighters-tones-like-these) | `The Pretender - AI` · FS1 CALMA · FS3 ESTRIB |
| 20 | Como si fueras a morir mañana | Voz con ambiente corto. | Base de crunch y estribillo con más drive. [Versión en directo de Leiva](https://www.sonymusic.es/actualidad/como-si-fueras-a-morir-manana-primer-adelanto-del-album-en-directo-madrid-nuclear-de-leiva/) | `Como si fueras - AI` · FS3 BASE · FS6 ESTRIB |
| 21 | Seven Nation Army | Voz centrada. | Drop Tune fijo a −12 semitonos para el motivo principal y escena sin octavador para guitarra. [Entrevista a Jack White](https://www.guitarplayer.com/players/jack-white-on-the-sounds-that-drive-the-white-stripes-raconteurs-and-dead-weather) | `Seven Nation Army - AI` · FS3 OCTAVA · FS6 GUITARRA |
| 22 | Can't Take My Eyes Off You | Compresión ligera y ambiente para la interpretación vocal. | Solo voz en este arreglo. | `Cant Take My Eyes - AI` |
| 23 | When the Sun Goes Down | Voz al frente con ambiente bajo. | Jazzmaster, limpio para la introducción y drive para la entrada de la banda. [Equipo de directo de Turner en 2006](https://musicteacher.com/resources/alex-turner-guitar-rig-2006) | `When Sun Goes Down - AI` · FS3 INTRO · FS6 BANDA |

Los solos de Like a Stone, Dani California, Arabella y Bailaremos tienen un realce nominal de +3 dB en la ruta de guitarra. En Like a Stone, RITMO deja el eco disponible para los acordes y desactiva el Wham al salir del solo. En Feeling Good, FS7 conmuta el megáfono. En Seven Nation Army, OCTAVA activa la transposición fija y GUITARRA recupera el registro normal.

La comprobación cubrió cadena, parámetros editados, escenas, entradas y salidas por rig, persistencia y orden. La prueba auditiva y el balance de niveles con la banda quedan para el ensayo. Las capturas privadas se conservan junto al respaldo USB previo. Una copia restaurable de los rigs nuevos requiere una exportación posterior por USB Transfer.
