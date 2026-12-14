# FreestyleVault

Datos de competiciones de freestyle, temporadas, participantes, batallas y clasificaciones.

El esquema de SQLite está en [schema/catalog.sql](schema/catalog.sql). Cada carpeta de `data/` corresponde a una tabla. Los archivos JSON Lines contienen una fila por línea en UTF-8. Los identificadores enlazan registros entre tablas.

En las batallas, `replica_count` indica el número de réplicas disputadas. Cero indica una victoria directa y `null` indica que el recuento se desconoce.

Para proponer correcciones, conserva los identificadores existentes e indica en la propuesta la competición, el evento, el cambio y la fuente que lo respalda.
