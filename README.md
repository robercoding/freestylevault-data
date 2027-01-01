# FreestyleVault

Datos de competiciones de freestyle, temporadas, participantes, batallas y clasificaciones.

El esquema de SQLite está en [schema/catalog.sql](schema/catalog.sql). Cada carpeta de `data/` corresponde a una tabla. Los archivos JSON Lines contienen una fila por línea en UTF-8. Los identificadores enlazan registros entre tablas.

En las batallas, `replica_count` indica el número de réplicas disputadas. Cero indica una victoria directa y `null` indica que el recuento se desconoce.

Para proponer correcciones, conserva los identificadores existentes e indica en la propuesta la competición, el evento, el cambio y la fuente que lo respalda.

## Versión 1.0.10

El catálogo contiene 9.953 batallas y 4.019 perfiles. Para generar SQLite y el manifiesto, ejecuta `python3 build_catalog.py` desde la raíz y consulta la carpeta `dist/`.

En el esquema v5, `battles.event_block` sustituye a `matchday_block`. Es un entero positivo que agrupa cruces dentro del mismo evento. Si está vacío, el bloque se desconoce o no corresponde. El orden de los cruces lo indica `display_order`.

Los eventos con `event_semantics_key = 'world_record'` se presentan en el historial y quedan fuera de las estadísticas competitivas de los participantes y del jurado.
