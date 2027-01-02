# FreestyleVault

Datos de competiciones de freestyle, temporadas, participantes, batallas y clasificaciones.

El esquema de SQLite está en [schema/catalog.sql](schema/catalog.sql). Cada carpeta de `data/` corresponde a una tabla. Los archivos JSON Lines contienen una fila por línea en UTF-8. Los identificadores enlazan registros entre tablas.

En las batallas, `replica_count` indica el número de réplicas disputadas. Cero indica una victoria directa y `null` indica que el recuento se desconoce.

Para proponer correcciones, conserva los identificadores existentes e indica en la propuesta la competición, el evento, el cambio y la fuente que lo respalda.

## Versión 1.0.10

El catálogo contiene 9.953 batallas y 4.019 perfiles. Para generar SQLite y el manifiesto, ejecuta `python3 build_catalog.py` desde la raíz y consulta la carpeta `dist/`.

En el esquema v5, `battles.event_block` sustituye a `matchday_block`. Es un entero positivo que agrupa cruces dentro del mismo evento. Si está vacío, el bloque se desconoce o no corresponde. El orden de los cruces lo indica `display_order`.

Los eventos con `event_semantics_key = 'world_record'` se presentan en el historial y quedan fuera de las estadísticas competitivas de los participantes y del jurado.

## Colaborar

Trabaja desde `develop` y abre una pull request con los cambios en JSON Lines. Mantén una fila por línea, el orden por clave y las claves existentes. Usa únicamente fuentes oficiales del organizador o la competición. Enlaza la publicación o el vídeo con el minuto correspondiente, explica las diferencias y deja los datos sin confirmar en revisión. Las peticiones de réplica del jurado no cuentan como rondas disputadas. No publiques credenciales, material privado ni enlaces temporales.

## Validación y versiones

**Build editorial catalog** valida los cambios, reconstruye SQLite y adjunta el manifiesto con los recuentos, el commit y SHA-256. Para descargar una versión estable consulta [Releases](https://github.com/robercoding/freestylevault-data/releases). Los cambios de `develop` pueden estar pendientes de publicación.

Tras comprobar el artefacto en staging, los mantenedores ejecutan **Publish editorial catalog** desde `develop` con la etiqueta, el identificador de la compilación validada y un resumen. Se distribuye el mismo archivo comprobado. El esquema v4 se conserva únicamente para lectores históricos.

## Esquema v6 · Votaciones

Una batalla puede tener varias votaciones. En los datos editoriales usa IDs positivos estables en `battle_voting_sessions`. El orden y la fase son independientes. El último momento puede ser un parcial de un formato acumulativo. Solo usa `effect=decisive` si esa decisión otorga la victoria global. Un orden, efecto o marcador desconocido no se deduce de los PTB.

En `battle_voting_results` registra los lados elegibles con los IDs de `battle_slots` y el valor publicado en la unidad de la sesión cuando se conozca. En `battle_judge_votes` registra una elección por juez y votación, con procedencia. Una petición de réplica no cuenta como voto a un lado.

Para conservar la compatibilidad, la compilación genera las votaciones finales históricas a partir de las elecciones no nulas de `battle_judges`. Reserva el ID negativo de la batalla para esa proyección y corrige el voto original solo en `battle_judges`. Los PTB y el voto del público mantienen sus tablas. No sumes el resumen histórico a los votos por sesión. La procedencia original del voto histórico se consulta en la fila de juez de la batalla, que puede documentar también tarjetas.
