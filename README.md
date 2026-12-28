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

## Visor de directo

Abre el [visor de directo en GitHub Pages](https://educanovas93.github.io/algunos-indios-headrush/). La biblioteca LAB presenta las 23 canciones con sus cadenas, pulsadores y escenas. Selecciona un bloque para ver los ajustes. Los diseños LAB y las capturas de la Prime tienen su propio filtro.

En Windows, abre **Actualizar Prime.cmd** desde esta carpeta con HeadRush Remote activo. El visor recibe el inventario y los detalles del rig que está cargado. Selecciona otro rig en la pedalera y vuelve a abrir el acceso cuando quieras registrar otra cadena. Si el navegador no abre la captura automáticamente, importa el último JSON de `backups/visor-prime` desde el botón **Importar captura**.

El historial compara las últimas 12 capturas por rig en ese navegador. Incluye sustituciones de bloques, ajustes, cambios de pulsador, colores y acciones de escenas. El colector usa exclusivamente GET a la Prime en la LAN. Los datos viajan localmente al navegador y se guardan en la carpeta privada y en el almacenamiento del navegador. La web de GitHub Pages sirve la interfaz y la biblioteca de diseño.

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

## Rediseño de directo · LAB

Los primeros `-AI` fueron ajustes sobre rigs existentes. La auditoría confirma que Lonely Boy cambió un bloque de drive, Like a Stone añadió un realce y varios temas nuevos se montaron sobre Lapsus. Los `-LAB` reconstruyen el orden y los bloques de voz y guitarra para las 23 canciones. Conservan de forma puntual el motivo de pitch de Lonely Boy, el Wham y el Tape Echo de Like a Stone, las octavas vocales de Arctic Monkeys y la voz The Brokes y el Feedback de intro de Reptilia.

El diseño usa las salidas por rig registradas en la edición anterior como punto de partida. En Feeling Good, la guitarra auxiliar queda con la salida atenuada del rig anterior. Las cadenas son aproximaciones para tocar en directo con la Telecaster y la Jazzmaster. Los valores de compresión, niveles y ambiente quedan pendientes de escucha con el SM7B y la banda.

Cada pulsador de sección tiene dos estados. La primera pisada cambia a la sección indicada. La siguiente restablece los bloques de la base de esa canción. Cuando hay dos secciones alternativas, cada pulsador también desactiva los efectos incompatibles de la otra. Los controles independientes de feedback, armonía, Wham y phaser conservan sus funciones. [Escenas de dos estados en la guía de HeadRush](https://cdn.inmusicbrands.com/Software/SGEE/HeadRush%20Prime%20-%20User%20Guide%20-%20v4.1.0.pdf#page=34)

En Feeling Good, FS7 MEGAFONO alterna la distorsión filtrada y conserva la compresión y la reverb en ambos estados. La revisión de la edición anterior detectó una salida vocal atenuada y una pérdida de ganancia de compensación en el compresor. El diseño recupera ese nivel nominal en la salida vocal del rig. La escucha con el SM7B y el ajuste final de volumen quedan pendientes.

Se generaron 23 archivos de rig y una setlist separada. Se validaron localmente los bloques, los rangos de parámetros, los pulsadores, las referencias entre rigs y la setlist. La copia sigue pendiente de importación y verificación física en la Prime.

| # | Canción | Voz | Guitarra | Mandos |
| --- | --- | --- | --- | --- |
| 1 | Lonely Boy | Graphic EQ 2 → DynIII Comp → AIR Delay → Eleven Reverb | Wham → Round Fuzz → 59 Deluxe Gain Mod → 1x12 Tweed Lux → Tape Echo | FS6 FUZZ ↔ RIFF · FS8 S-BEND |
| 2 | Under the Bridge | De-Esser → Graphic EQ 2 → DynIII Comp → Eleven Reverb | Sin toma de guitarra en el arreglo | Voz base |
| 3 | Best of You | De-Esser → Graphic EQ 2 → DynIII Comp → Eleven Reverb | K Drive → D1 Dist → 92 Treadplate Raw → 4x12 Classic 30W → Graphic EQ | FS6 ESTRIB ↔ VERSO |
| 4 | Like a Stone | De-Esser → Graphic EQ 2 → DynIII Comp → Eleven Reverb | Wham → Up Tune → Green JRC-OD → 82 Lead 800 50W → 4x12 65W → Tape Echo → Graphic EQ | FS1 WHAM · FS6 Tape Echo · FS8 SOLO +3 ↔ RITMO |
| 5 | Demons | De-Esser → Graphic EQ 2 → DynIII Comp → AIR Delay → Eleven Reverb | K Drive → 67 Black Duo → 2x12 Black Panel Duo | FS6 ESTRIB ↔ VERSO |
| 6 | Radioactive | Graphic EQ 2 → DynIII Comp → AIR Delay → Eleven Reverb | Oct Fuzz → 05 Tangerine 30 Ch2 → 4x12 Classic 30W → Graphic EQ | FS6 IMPACTO ↔ BASE |
| 7 | Do I Wanna Know? | Graphic EQ 2 → DynIII Comp → Vocal Harmony → AIR Delay → Eleven Reverb | Drop Tune → Round Fuzz → 59 Tweed Prince → 1x8 Custom → Graphic EQ | FS4 GRAVE ↔ RIFF · FS6 OCT VOZ |
| 8 | Los perros | De-Esser → Graphic EQ 2 → DynIII Comp → Eleven Reverb | K Drive → Black Death → 05 Tangerine 30 Ch1 → 4x12 Classic 30W → Graphic EQ | FS6 PUNCH ↔ BASE |
| 9 | Marisol | De-Esser → Graphic EQ 2 → DynIII Comp → Eleven Reverb | Black Death → 68 Plexiglas 50W → 4x12 Green 25W → Graphic EQ | FS6 PUNCH ↔ BASE |
| 10 | Feeling Good | De-Esser → Graphic EQ 2 → DynIII Comp → Vocal Distortion → Eleven Reverb | 66 AC Hi Boost → 2x12 AC Blue | FS7 MEGAFONO ↔ VOZ |
| 11 | Dani California | De-Esser → Graphic EQ 2 → DynIII Comp → Eleven Reverb | Orange Phaser → Tri Fuzz → D1 Dist → 69 Plexiglas 100W → 4x12 Green 25W → AIR Reverb → Graphic EQ | FS4 ESTRIB ↔ ACOMP · FS6 SOLO +3 ↔ ACOMP · FS7 PHASER |
| 12 | Matanza en el Hotel | De-Esser → Graphic EQ 2 → DynIII Comp → Eleven Reverb | Black Death → 82 Lead 800 50W → 4x12 65W → Graphic EQ | FS6 EMPUJE ↔ RIFF |
| 13 | R U Mine? | Graphic EQ 2 → DynIII Comp → Vocal Harmony → AIR Delay → Eleven Reverb | Round Fuzz → K Drive → 59 Tweed Deluxe → 1x12 Tweed Lux → Graphic EQ | FS4 FUZZ +2 ↔ RIFF · FS6 OCT VOZ |
| 14 | Reptilia | Greener 2 → 99 PV51 II Clean → 1x8 Custom → DynIII Comp → AIR Delay | Feedback → K Drive → D1 Dist → 65 Black SR → 4x10 Black SR → Graphic EQ | FS5 INTRO FB · FS6 RIFF ↔ RITMO |
| 15 | Can't Stop | De-Esser → Graphic EQ 2 → DynIII Comp → Eleven Reverb | Sin toma de guitarra en el arreglo | Voz base |
| 16 | Lapsus | De-Esser → Graphic EQ 2 → DynIII Comp → Eleven Reverb | Black Death → 89 SL-100 Crunch → 4x12 Green 25W → Graphic EQ | FS6 PUNCH ↔ BASE |
| 17 | Arabella | Graphic EQ 2 → DynIII Comp → Vocal Harmony → AIR Delay → Eleven Reverb | Round Fuzz → Black Death → 69 Plexiglas 100W → 4x12 Green 25W → Graphic EQ | FS5 OCT VOZ · FS6 SOLO +3 ↔ RIFF |
| 18 | Bailaremos | De-Esser → Graphic EQ 2 → DynIII Comp → Eleven Reverb | K Drive → Black Death → 68 Plexiglas 50W → 4x12 Green 25W → Tape Echo → Graphic EQ | FS6 SOLO +3 ↔ RITMO |
| 19 | The Pretender | De-Esser → Graphic EQ 2 → DynIII Comp → Eleven Reverb | D1 Dist → 66 AC Hi Boost → 2x12 AC Blue → AIR Reverb → Graphic EQ | FS6 BANDA ↔ INTRO |
| 20 | Como si fueras a morir mañana | De-Esser → Graphic EQ 2 → DynIII Comp → Eleven Reverb | K Drive → 64 Black Lux Norm → 1x12 Black Panel Lux → Tape Echo → Graphic EQ | FS6 ESTRIB ↔ VERSO |
| 21 | Seven Nation Army | Graphic EQ 2 → DynIII Comp → AIR Delay → Eleven Reverb | Drop Tune → Tri Fuzz → 67 Black Duo → 2x12 Black Panel Duo → Graphic EQ | FS4 SOLO +2 ↔ OCTAVA · FS6 GUITARRA ↔ OCTAVA |
| 22 | Can't Take My Eyes Off You | De-Esser → Graphic EQ 2 → DynIII Comp → Eleven Reverb | Sin toma de guitarra en el arreglo | Voz base |
| 23 | When the Sun Goes Down | De-Esser → Graphic EQ 2 → DynIII Comp → Eleven Reverb | Black Death → 05 Tangerine 30 Ch1 → 2x12 B30 → Graphic EQ | FS6 BANDA ↔ INTRO |

### Referencias de las decisiones

- **Reptilia**. Gordon Raphael describe la saturación del Avalon 737 y la compresión añadida para la voz de *Room on Fire*. También sitúa los Fender DeVille y Jekyll & Hyde en el sonido de guitarras de esas sesiones. El rig conserva la voz The Brokes como adaptación probada y distingue la saturación vocal del Feedback de guitarra que toca el músico en la intro. [Raphael en Gearspace](https://gearspace.com/threads/interview-with-gordon-raphael.1395525/) · [Tape Op](https://device.report/m/08e686b5c80ba98ba3cedcc3f84c52c37b3d2ed06dc066790fcb2c234c38559d.pdf#page=46)
- **Lonely Boy y Like a Stone**. Auerbach habla de cambios de octava y su preferencia por fuzz y boost. Morello identifica delay y una octava arriba en el solo. Se conservan el S-Bend y el Tape Echo que usa la banda y se añade una opción fija de +12 semitonos para Morello. [Auerbach en Guitar World](https://www.guitarworld.com/gw-archive/interview-guitarist-dan-auerbach-discusses-gear-influences-and-latest-black-keys-album-el-camino) · [Morello sobre el solo](https://www.reddit.com/r/Music/comments/dib07s/i_am_tom_morello_guitarist_and_cofounder_of_rage/) · [Equipo de Morello](https://www.premierguitar.com/artists/tom-morello-interview?page=3)
- **Arctic Monkeys**. El combo compacto y el grave opcional de *AM* se apoyan en lo que Turner cuenta del Rickenbacker pequeño y en la documentación de su POG en directo. Para *When the Sun Goes Down* se usa la combinación de un ampli tipo Orange y un pedal tipo RAT, basada en su equipo de esa época. [Turner sobre AM](https://www.nme.com/photos/the-ultimate-guide-to-arctic-monkeys-am-1428086) · [Equipo de AM](https://mixdownmag.com.au/features/gear-rundown-alex-turner/) · [Equipo de 2006](https://musicteacher.com/resources/alex-turner-guitar-rig-2006)
- **Foo Fighters**. La familia Mesa para *Best of You* y el carácter Vox para la intro de *The Pretender* son referencias de equipo de Grohl. El contraste entre la intro y la entrada de banda sigue la descripción del mezclador Rich Costey. [Vintage Guitar](https://www.vintageguitar.com/41233/) · [Rich Costey en Sound On Sound](https://www.soundonsound.com/techniques/secrets-mix-engineers-rich-costey)
- **Red Hot Chili Peppers**. La voz principal de *Under the Bridge* se deja con dinámica y ambiente. La grabación incluye un coro real. Para *Can't Stop* se prioriza el fraseo rítmico. El fuzz del solo final de *Dani California* y los contrastes de guitarra se inspiran en las descripciones de Frusciante. [Sesiones de Under the Bridge](https://www.worldradiohistory.com/Archive-All-Music/Billboard/90s/1991/BB-1991-09-28.pdf#page=26) · [Kiedis sobre Can't Stop](https://www.rhcpsessions.com/cant-stop) · [Frusciante en Total Guitar](https://www.musicradar.com/news/classic-interview-john-frusciante-red-hot-chili-peppers) · [Equipo de Stadium Arcadium](https://www.groundguitar.com/tone-breakdown/john-frusciantes-gear-on-stadium-arcadium-guitars-amps-pedals-and-effects-explained/)
- **Muse, Imagine Dragons, Jack White y Frankie Valli**. Se pasó el megáfono de *Feeling Good* a una escena dedicada, se prepararon dos ambientes de voz distintos para *Demons* y *Radioactive*, se implementó la octava grave de *Seven Nation Army* y se tomó a Frankie Valli como referencia para *Can't Take My Eyes Off You*. [Muse y el megáfono en directo](https://skopemag.com/2010/02/28/muse-brings-colossal-sounds-to-gwinnett-arena) · [Abbey Road](https://www.abbeyroad.com/news/20-years-of-muses-origin-of-symmetry-the-story-behind-the-record-3012) · [Dan Reynolds sobre Demons](https://www.grammy.com/news/imagine-dragons-songs-stories-believer-radioactive-thunder-enemy-mercury-act-1-2-new-album-2022-dan-reynolds-interview/) · [Grabación de Radioactive](https://www.grammy.com/news/the-making-of-imagine-dragons-radioactive/) · [Jack White en Guitar Player](https://www.guitarplayer.com/players/jack-white-on-the-sounds-that-drive-the-white-stripes-raconteurs-and-dead-weather) · [Frankie Valli en Fresh Air](https://freshairarchive.org/segments/valli-and-four-seasons-back-jersey-beat)
- **Arde Bogotá, Sexy Zebras, Ultraligera y Leiva**. Las escenas de refuerzo, las EQ y los modelos de amplificador se eligieron para las partes de acompañamiento y solo del directo. Las entrevistas y los créditos orientan el carácter y la dinámica. Las cadenas exactas de estudio para esas partes siguen sin confirmar. [Arde Bogotá sobre Cowboys de la A3](https://es.rollingstone.com/a-un-lado-de-la-carretera-junto-a-arde-bogota/) · [Sexy Zebras sobre Bravo y Marisol](https://www.rtve.es/play/audios/el-tipico-programa/sexy-zebras-presentan-bravo-10-05-25/16573256/) · [Créditos de Bailaremos](https://www.qobuz.com/es-es/album/calle-liberacion-sexy-zebras/hpfscwlqkc4ob) · [Ultraligera sobre Matanza](https://gentemadrid.es/personajes/en-esta-epoca-de-buenismo-conmueve-aquello-de-lo-que-no-hablarias-en-una-comida-familiar-JF18849088) · [Ultraligera sobre Lapsus](https://los40.com/2026/02/27/ultraligera-estrena-lapsus-su-primer-single-de-su-nueva-etapa-queremos-algo-autentico-no-un-rock-descafeinado/) · [Leiva y Carlos Raya en Madrid Nuclear](https://www.sonymusic.es/actualidad/como-si-fueras-a-morir-manana-primer-adelanto-del-album-en-directo-madrid-nuclear-de-leiva/)
