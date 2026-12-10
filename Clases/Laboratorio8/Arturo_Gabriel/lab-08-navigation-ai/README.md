# Laboratorio 8 de Godot 2D

Abre `project.godot` en Godot 4.7.2 y pulsa **F5**. La escena inicial es `scenes/levels/navigation_lab.tscn`. El objetivo controlable es el rombo verde.

| Control | Acción |
| --- | --- |
| W, A, S, D | Mover el objetivo |
| J | Atacar en la dirección actual |
| E | Usar el portal morado al estar cerca |
| T | Encender o apagar la señal de objetivo |
| F | Activar o desactivar el modo amenaza |
| V | Activar o desactivar el avoidance |
| G | Mostrar u ocultar rutas y métricas |

## Recorrido de prueba

1. Mantén visible la señal de objetivo y desplázate al norte o al sur del obstáculo. Los navegantes recalculan sus rutas para usar el corredor apropiado. En el último tramo desaceleran al acercarse al destino.
2. Entra al sector aislado con **E** desde el portal del lado derecho. Los enemigos que siguen el objetivo atraviesan el enlace y registran el cruce en el contador.
3. Apaga la señal con **T**. Tras un breve período de memoria, vuelven a su origen en `RETURN`, atraviesan el portal si hace falta y pasan a explorar una zona acotada en `WANDER`.
4. Acércate a los enemigos y pulsa **F** para que se alejen. Desactiva el modo amenaza para continuar con la persecución o el retorno según el estado de la señal.
5. Cuando los agentes converjan, usa **V** para comparar el avoidance. Con **G** alternas la visualización de los destinos, los siguientes puntos, las rutas y los estados.

## Implementación

La malla de navegación tiene dos superficies transitables. Excluye el obstáculo central y deja margen para el radio físico de los agentes. `NavigationLink2D` conecta ambas superficies. Cuando el agente emite `link_reached`, el enemigo ejecuta la teletransportación, reinicia la velocidad y recalcula el resto de la ruta.

`EnemyNavigator` decide el destino según su estado. `NavigationAgent2D` calcula la ruta y la velocidad de avoidance. `NavigationSteering` calcula las velocidades de seek, arrive y flee, y varía gradualmente el rumbo de wander. La persecución actualiza el destino con mayor frecuencia cerca del objetivo. El combate conserva los componentes de la semana 6 y la escena `ai_lab.tscn` de la semana 7 sigue disponible.

Las ampliaciones son los tres agentes simultáneos con avoidance, wander acotado, el portal que ejecuta una acción especial, la actualización adaptativa del objetivo y el dibujo de rutas con métricas.

## Verificación en Godot 4.7.2

| Prueba | Resultado |
| --- | --- |
| Región y pathfinding | La malla se sincronizó, excluyó el centro del obstáculo y los agentes lo rodearon |
| Ruta dinámica y CHASE | Mover el objetivo cambió de corredor norte a sur |
| Seek y arrive | El agente avanzó hacia su siguiente punto y redujo su velocidad en el último tramo |
| RETURN y link | El enlace activó el cruce en ambos sentidos y el agente volvió a su origen |
| Avoidance | En una prueba controlada con tres agentes, la separación mínima fue de unos 18 px con avoidance y 6 px sin él |
| Flee y wander | El agente se alejó de la amenaza y exploró sin salir de su zona de patrulla acotada |
| Depuración | La interfaz mostró el estado, el número de puntos, la distancia al destino y los cruces, con rutas y puntos superpuestos en el mapa |
| Combate | Verifiqué daño en ambos sentidos y que la muerte desactiva la participación del enemigo en navegación y combate |

## Respuestas de reflexión

1. El pathfinding calcula una ruta hacia el destino a través de la malla. El avoidance ajusta la velocidad en el entorno inmediato para separarse de otros agentes.
2. `CollisionShape2D` define una forma para las consultas y colisiones físicas. La malla representa las superficies transitables, sus conexiones y los márgenes disponibles para navegar.
3. `get_next_path_position()` actualiza el seguimiento de la ruta y devuelve el siguiente punto hacia el que debe moverse el personaje.
4. Actualizar a intervalos reduce consultas y evita recalcular cuando el objetivo apenas se mueve. Un intervalo menor cerca del objetivo mantiene la respuesta.
5. Seek apunta al destino con la velocidad solicitada. Arrive reduce progresivamente esa velocidad dentro de un radio de llegada.
6. Mantener el rumbo y variar el ángulo gradualmente evita giros bruscos y cambios erráticos de dirección.
7. `NavigationLink2D` agrega al cálculo una conexión explícita entre superficies que, por ejemplo, separa un hueco.
8. El enlace representa una conexión en el grafo. El juego ejecuta el salto, aplica su movimiento y gestiona el aterrizaje.
9. La FSM decide cuándo perseguir, regresar, huir o atacar. El agente calcula cómo desplazarse hacia el destino que el estado eligió.
