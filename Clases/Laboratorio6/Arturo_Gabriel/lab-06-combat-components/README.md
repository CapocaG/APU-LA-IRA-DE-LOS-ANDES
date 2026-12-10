# Laboratorio 6 de Godot 2D

Abre `project.godot` con Godot 4.7.2 y pulsa **F5**. La escena inicial es `scenes/levels/combat_lab.tscn`.

| Tecla | Acción |
| --- | --- |
| A / D | Moverse |
| Espacio | Saltar |
| Mayús | Dash |
| J | Ataque básico de 20 puntos |
| K | Ataque pesado de 35 puntos, con más preparación y recuperación |

Los dos muñecos tienen 60 puntos de vida. Acércate lo suficiente para alcanzar a ambos con un solo golpe. Cruza la bandera para activar el checkpoint. La trampa se activa por pulsos y quita 25 puntos. El cristal verde recupera hasta 35 puntos de vida. Para probar el respawn, permanece en la zona de la trampa hasta perder toda la vida.

## Implementación

`HealthComponent` administra la vida y emite señales. `HitboxComponent` detecta los objetivos durante la ventana ofensiva y `HurtboxComponent` aplica el daño e impide impactos durante la invulnerabilidad. Los recursos `AttackData` controlan daño, empuje, hitstun e invulnerabilidad. Las pistas de métodos de `AnimationPlayer` abren y cierran la hitbox junto con el arco visible del golpe.

Las ampliaciones incluidas son el ataque pesado con su propio recurso, las barras sobre los muñecos, el cristal de curación y la trampa que reutiliza los componentes de combate.

## Pruebas realizadas

| Prueba | Resultado en Godot 4.7.2 |
| --- | --- |
| Ventana ofensiva | Cerrada al iniciar la animación y después de los fotogramas activos |
| Daño y múltiples objetivos | El golpe básico redujo de 60 a 40 la vida de ambos muñecos |
| Daño único | Cada objetivo perdió vida una sola vez durante ese golpe |
| Knockback | Ambos objetivos se desplazaron alejándose del jugador |
| Invulnerabilidad y HURT | Un segundo impacto inmediato fue ignorado y la reacción tomó el control |
| HUD y curación | La trampa bajó la barra a 75 y el cristal la devolvió a 100 |
| DEAD y respawn | El jugador ignoró el ataque, volvió al checkpoint con 100 de vida y velocidad cero |
| Ataque pesado y muerte del muñeco | El ataque pesado aplicó 35 puntos y el muñeco dejó de moverse al llegar a cero |

## Respuestas de reflexión

1. El componente de vida emite `died`. Cada entidad puede reaccionar con su propia animación, eliminación o reaparición.
2. El cuerpo físico resuelve el contacto con el escenario. La hurtbox detecta ataques que pueden dañar a la entidad.
3. Un `Resource` permite editar y compartir parámetros de ataque desde el Inspector y crear variantes con la misma lógica.
4. `already_hit` registra qué hurtboxes alcanzó un ataque. Un mismo golpe puede alcanzar a varios objetivos una vez a cada uno.
5. La ventana activa hace coincidir el daño con el contacto que indica la animación y permite ajustar la preparación y la recuperación.
6. Las capas filtran qué equipo puede recibir un golpe y permiten prevenir el autoimpacto y el fuego amigo desde la configuración.
7. `HURT` conserva el empuje y el tiempo de reacción. `DEAD` bloquea la locomoción y los ataques hasta el respawn.
8. La IA puede reutilizar el componente de vida, las áreas de combate, los recursos de ataque y sus señales. El comportamiento del enemigo decide cuándo inicia el ataque.
