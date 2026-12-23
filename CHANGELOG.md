# Prueba vocal con ampli en Dual

Se verificó en una copia que los modelos secundarios de overdrive, ampli y pantalla pueden ocupar huecos vocales sin alterar las instancias de guitarra. Se comprobó el ruteo, los bloques protegidos y las asignaciones de pulsadores después de guardar. La configuración y las capturas quedan en el respaldo privado.

# Prueba de inserción vocal

Al insertar Vocal Distortion en un hueco de una cadena Dual, el firmware asignó automáticamente un pulsador libre. Se devolvió el pulsador a su estado anterior y se verificaron por lectura el bloque, la cadena de guitarra, las entradas, las salidas y las asignaciones tras guardar. Las capturas permanecen fuera del repositorio público.

# Validación en la Prime

Se verificó un respaldo por USB Transfer comparando archivos con SHA-256. Se creó una copia de un rig Dual con `saveRigAs` y se confirmó su identidad por lectura antes de editar. Se liberaron las asignaciones vocales previstas, se vaciaron los slots vocales autorizados y se ajustó el Mix de la reverb vocal. Tras `saveRig`, la lectura confirmó los cambios y la conservación de la guitarra y las salidas. Las capturas y los respaldos quedan fuera del repositorio público.

# 0.4.0

Simulación local de cadena vocal Dual con plan privado, control de dependencias de escenas, diferencias permitidas y ensayo de reversión. Sin escritura física.

# 0.3.0

Comparación de capturas, verificación SHA-256, recuperación de archivos locales y ensayo de reversión en memoria.

# 0.2.0

Inspección GET de pulsadores y escenas con validación de modelos y pruebas de segundo estado.

# 0.1.0

Primer inspector GET y offline, catálogo por slot, entrada vocal, conversión lineal y exponencial, pruebas sintéticas. Sin escritura.
