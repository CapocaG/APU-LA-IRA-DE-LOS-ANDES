# Laboratorio 13 · Interfaz e inventario

Abre `project.godot` en Godot 4.7.2, pulsa **F5** e inicia o continúa la campaña. El mismo paquete de interfaz se instancia en sus tres niveles.

| Tecla o botón | Acción |
| --- | --- |
| I / Y | Abrir o cerrar el inventario |
| Esc / Start | Pausar o cerrar la ventana activa |
| 1–5, rueda o botones superiores del mando | Seleccionar acceso rápido |
| E / X | Usar el objeto seleccionado |
| Flechas o cruceta | Cambiar el foco en el menú |
| Enter / A | Activar el botón enfocado |
| R | Volver al checkpoint |

En el primer nivel, el primer objeto naranja añade una poción. Las espinas que siguen al primer checkpoint permiten probar la recuperación de vida. La llave es coleccionable y la bolsa de monedas otorga puntos al abrirla.

## Game UI Pack

- El HUD observa señales de vida, progreso e inventario. La pausa y la mochila comparten un controlador de pantalla que congela el mundo, asigna foco y lo libera al cerrar.
- `ItemData` describe la poción, la llave y la bolsa. `InventoryComponent` mantiene veinte ranuras y aplica los límites de cada pila. `InventoryUse` valida el uso y comunica el resultado a la interfaz.
- La cuadrícula instancia una escena de ranura reutilizable. La barra rápida muestra las cinco primeras. Las ampliaciones incluyen división completa de pilas, filtros y tooltips con descripción y cantidad máxima por pila.
- `game_theme.tres` comparte estilo y contraste entre HUD, pausa, mochila y menú. Los paneles se distribuyen con anchors y Containers.
- El guardado v2 contiene un arreglo con IDs y cantidades por ranura. Un archivo v1 válido se carga con inventario vacío. Los IDs que ya no existen se descartan durante la restauración. Cada checkpoint y final de nivel guarda el inventario.
- Esta copia usa el perfil `user://` de `Lab13_Interfaz`. Para migrar una partida real de la semana 12, copia su `savegame.json` al perfil de la semana 13 antes de elegir **Continuar**. El original queda en la carpeta del laboratorio anterior.

## Matriz de pruebas en Godot 4.7.2

| Caso | Resultado observado |
| --- | --- |
| UI01 / UI02 · 1280×720, 1024×768 y 1600×900 | Panel centrado dentro del área visible |
| UI03 · Pausa | El mundo dejó de moverse y el foco quedó en Reanudar |
| UI04 · Navegación | Flechas, Enter y eventos de mando de Godot navegaron los botones |
| UI05 · Mochila vacía | Veinte ranuras y cinco accesos visibles sin errores |
| UI06 · Mochila llena | Rechazó la adición sin alterar el contenido |
| UI07 · Guardado anterior | La versión 1 cargó con inventario vacío |
| UI08 · ID desconocido | La ranura quedó vacía y la UI siguió funcionando |
| HUD y barra rápida | Vida, puntos y cantidades se actualizaron. El clic en una ranura seleccionó el acceso |
| Apilado, filtro y consumo | Ocho pociones se dividieron en pilas de cinco y tres. Usar una redujo el conteo y curó al jugador |
| Reinicio del juego | Un segundo proceso recuperó las cantidades y la posición de las pilas |

La regresión está en `tests/ui_inventory_regression.gd`. Ejecuta la prueba y luego repite con `-- --reopen` usando un directorio APPDATA de prueba cuyo nombre incluya `lab13-test-`. También pasaron las regresiones de las semanas 11 y 12.

## Reflexión

1. Control es la base de los elementos de interfaz. Container es un Control que organiza el tamaño y la posición de sus hijos.
2. Los anchors relacionan un elemento con su padre. Los Containers distribuyen espacio entre controles que pueden cambiar de tamaño o cantidad.
3. Un Theme centraliza colores, tipografía, estados y estilos reutilizables.
4. El HUD refleja la vida mediante señales. Los componentes de gameplay validan y aplican el daño o la curación.
5. `grab_focus()` establece el punto inicial de navegación con teclado o mando cuando se abre una pantalla.
6. Varias ranuras comparten el mismo ItemData. Cada ranura necesita su propia cantidad.
7. Conviene guardar el ID estable, la cantidad y la posición de cada ranura.
8. La versión permite distinguir estructuras antiguas y migrarlas antes de aplicarlas.
9. Un controlador decide qué pantalla está activa, consume el input de apertura o cierre y asigna el foco solo a esa pantalla.
10. Cada jugador necesitaría sus propios datos, viewport o controles de HUD y ámbito de input. El servidor validaría cambios de inventario y enviaría el estado correspondiente.
