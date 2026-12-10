# Laboratorio 12 · Múltiples niveles y persistencia

Abre `project.godot` en Godot 4.7.2 y pulsa **F5**. El menú permite iniciar una partida, continuar desde el último guardado válido o borrar el progreso con confirmación.

| Control | Acción |
| --- | --- |
| A / D | Moverse |
| Espacio | Saltar |
| Mayús | Dash |
| R | Volver al checkpoint activo |
| Esc | Volver al menú |

La campaña conecta **Ladera de cobre**, **Galería de niebla** y **Santuario del alba**. Recoge gemas y toca una bandera para activar un checkpoint. La bandera activa cambia de color. La salida de cada nivel guarda el avance y abre el siguiente con fundido. La última salida registra la campaña como completada.

## Organización

- `LevelData` describe el nivel, su escena y la siguiente salida. `LevelCatalog` resuelve sus identificadores.
- `GameState` mantiene el nivel, checkpoint, puntos, gemas y finalización durante la sesión.
- `SaveManager` escribe `user://savegame.json` con versión 1. Valida el archivo temporal antes de publicar el guardado y mantiene un respaldo de la última copia principal válida. Un archivo inválido se rechaza antes de modificar la sesión.
- Las gemas tienen ID por nivel. Se persisten al activar un checkpoint o finalizar un nivel. El checkpoint guarda su ID y se resuelve contra los marcadores de la escena. Si el ID dejó de existir, se usa `DefaultSpawn`.
- Las ampliaciones incluyen reinicio desde el checkpoint, respaldo, fundido e indicador animado de autosave. Las arenas anteriores siguen disponibles en el editor.

## Matriz de pruebas

Ejecutadas en Godot 4.7.2 con tres procesos separados y un directorio de datos de prueba.

| Caso | Resultado observado |
| --- | --- |
| P01 · Sin archivo | Continuar deshabilitado. Nueva partida abrió el nivel 1 |
| P02 · Nivel 1 en cp_02 | Al reabrir apareció en cp_02 con 100 puntos. La gema recogida siguió ausente |
| P03 · Nivel 2 guardado | Al reabrir cargó el nivel 2. La salida abrió el nivel 3 y la última salida volvió al menú |
| P04 · JSON corrupto | Se recuperó desde el respaldo válido. Sin respaldo, la carga fue rechazada |
| P05 · Checkpoint eliminado | Se cargó el nivel y se usó el punto inicial |
| P06 · Puntuación negativa | Se normalizó a cero |
| Versión o nivel desconocidos | La carga se rechazó |
| Caída | El jugador volvió al checkpoint activo |
| Borrar partida | Se eliminaron el guardado principal y su respaldo |

El script `tests/persistence_regression.gd` se ejecuta con `--prepare`, `--resume-one` y `--resume-two` en procesos separados. En Windows, usa un `APPDATA` de prueba cuyo nombre incluya `lab12-test-` para aislar los archivos de una partida real. También pasó la regresión de la semana 11.

## Reflexión

1. GameState conserva el progreso en memoria durante la sesión. SaveManager lo serializa y valida para recuperarlo más tarde.
2. El ID se puede resolver con el marcador actual aunque el diseñador mueva el checkpoint.
3. `res://` contiene los recursos del proyecto y puede quedar empaquetado como solo lectura. `user://` ofrece un directorio de escritura por usuario.
4. JSON representa objetos, arreglos, cadenas, números, booleanos y null.
5. Resolver el identificador contra el catálogo evita cargar una escena que no pertenece al flujo del juego.
6. La versión permite identificar formatos compatibles y decidir si procede una migración.
7. Un Resource almacena configuración como escenas y enlaces. La partida mantiene checkpoint, puntos, objetos recogidos y otros valores que cambian.
8. La persistencia emite resultados por señal. Cada interfaz decide cómo mostrarlos.
9. Hay que contemplar archivos incompletos, JSON mal formado, tipos incorrectos, versiones incompatibles y referencias a contenido eliminado.
