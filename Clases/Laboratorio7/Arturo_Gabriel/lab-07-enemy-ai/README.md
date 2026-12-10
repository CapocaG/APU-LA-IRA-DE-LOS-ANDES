# Laboratorio 7 de Godot 2D

Abre `project.godot` con Godot 4.7.2 y pulsa **F5** para iniciar `scenes/levels/ai_lab.tscn`.

| Tecla | Acción |
| --- | --- |
| A / D | Moverse |
| Espacio | Saltar |
| Mayús | Dash |
| J | Ataque básico |
| K | Ataque pesado |

## Recorrido de la arena

1. Al iniciar, observa la etiqueta del centinela. Pasa de `IDLE` a `PATROL` y se detiene brevemente en cada marcador.
2. Salta el muro hacia la izquierda y acércate al centinela. La etiqueta indica `CHASE` y un rombo se ilumina cuando te ve. A corta distancia pasa a `ATTACK`.
3. Vuelve detrás del muro y baja al suelo. El centinela sigue la última posición que vio durante un instante. Después entra en `RETURN`, vuelve a su zona de origen y reanuda la patrulla.
4. Ataca con J o K para provocar `HURT` y observa el empuje y la barra de vida. Al llegar a cero entra en `DEAD`. Pulsa F5 para reiniciar la prueba.
5. Salta el hueco a la derecha para probar al explorador. Es más rápido, tiene menos vida, ataca con mayor frecuencia y cada golpe hace menos daño.

## Configuración y ampliaciones

`enemy.tscn` monta los sensores, las animaciones y los componentes de combate de la semana 6. `patrol_enemy.gd` organiza los estados `IDLE`, `PATROL`, `CHASE`, `ATTACK`, `HURT`, `RETURN` y `DEAD`. Los puntos de patrulla son marcadores de la escena del nivel y se asignan en el Inspector. Los rayos de suelo y pared frenan el movimiento si el enemigo encuentra un borde o un obstáculo. Las capas de colisión conservan la matriz de la semana 6.

Las tres ampliaciones son tres puntos configurables por patrulla, un indicador visual al detectar al jugador y dos variantes que comparten el controlador. Cada variante usa parámetros y un recurso `AttackData` propios.

## Verificación en Godot 4.7.2

| Prueba | Resultado |
| --- | --- |
| IDLE y PATROL | El centinela esperó y recorrió A, B y C |
| Seguridad de plataforma | El explorador se detuvo antes del borde cuando se le asignó un destino fuera de su plataforma |
| Detección y visión | `DetectionArea` reconoció al jugador detrás del muro y `SightRay` detectó el obstáculo |
| CHASE y pérdida | Con visión despejada inició la persecución y conservó la última posición visible durante la espera |
| RETURN | Volvió a su punto de origen y entró en IDLE |
| ATTACK | La preparación no hizo daño, el golpe quitó 15 de vida y el cooldown impidió el ataque inmediato |
| HURT | El ataque del jugador redujo la vida, interrumpió la hitbox enemiga y produjo empuje |
| DEAD | Se desactivaron la IA, la detección y las áreas de combate |
| Componentes | Se usaron los mismos componentes de vida, hitbox y hurtbox en jugador y enemigos |

## Respuestas de reflexión

1. `DetectionArea` reconoce la presencia dentro de un radio. `SightRay` comprueba si el primer cuerpo en el trayecto es el jugador.
2. El jugador puede estar dentro del radio y quedar oculto por el escenario. Validar la visión evita iniciar la persecución a través de obstáculos.
3. `last_known_player_position` permite seguir hacia el último lugar observado durante una oclusión breve sin consultar la posición oculta.
4. `RETURN` mantiene al enemigo vinculado a su zona y le permite reanudar la patrulla tras perder al objetivo o superar el límite de persecución.
5. El rango limita los intentos a una distancia coherente con el golpe. El cooldown da tiempo para reaccionar entre ataques.
6. Los componentes compartidos aplican las mismas reglas de daño a jugadores y enemigos. Los recursos permiten ajustar cada ataque desde el Inspector.
7. Una secuencia extensa de condiciones mezcla prioridades, temporizadores y efectos de entrada y salida. Los estados permiten verificar cada transición y cancelar efectos como una hitbox activa.
8. Perseguir directamente funciona en tramos transitables, pero el enemigo no planea cómo rodear paredes o cruzar huecos. La navegación de la semana 8 puede aportar rutas a través de zonas alcanzables.
