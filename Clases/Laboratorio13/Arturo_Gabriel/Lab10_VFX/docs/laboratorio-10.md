# Laboratorio 10 de Godot 2D

Abre `project.godot` en Godot 4.7.2 y pulsa **F5**. La escena inicial es `scenes/levels/vfx_lab.tscn`.

| Control | Acción |
| --- | --- |
| A / D | Moverse |
| Espacio | Saltar y probar el polvo al aterrizar |
| Mayús | Dash con rastro direccional |
| J | Golpe básico |
| K | Golpe crítico, con más chispas, destello y shake |
| L | Alternar entre luz fija y luz dirigida con el cursor |
| N | Comparar noche con ambiente neutro |
| R | Reiniciar la arena y los muñecos |

## Recorrido de pruebas

1. Golpea a un muñeco con **J** y observa las chispas, el destello de luz y el flash del actor. Prueba **K** para comparar intensidades.
2. Salta y aterriza. Haz dash en ambos sentidos para ver cómo el rastro se sitúa detrás del jugador y deja de emitir al salir del estado.
3. Derriba un muñeco y observa el ruido de la disolución y la dispersión de sus fragmentos. El otro muñeco mantiene su material.
4. Enciende el seguimiento con **L** y mueve la luz alrededor de los pilares. Usa **N** para comparar la sombra y la luz contextual con el ambiente neutro.
5. El portal derecho muestra un aura pulsante con `TIME` y una textura ondulada por desplazamiento de `UV`. La zona de espinas permite observar el flash al dañar al jugador.

## Combat Feedback Pack

`VFXSpawner` agrupa y libera los efectos temporales. `VFXActorFeedback` recibe el daño confirmado de `HurtboxComponent` y las señales de aterrizaje y dash del jugador. Para usarlo en otra escena, añade ambos nodos y conecta el actor, sus visuales, su salud y su hurtbox desde el Inspector. La cámara compatible con `MathCamera` es opcional.

`FX_Hit` combina chispas, fragmentos y un destello de luz con Tween. El polvo, las chispas y la fragmentación se emiten como ráfagas. Dash usa un emisor continuo, activo durante el estado. El shader de actor aplica flash y disolución con una copia del material por actor. Los shaders de pulso y distorsión calculan sus animaciones usando `TIME`. Los recursos editables están en `materials/`, `shaders/` y `scenes/vfx/`.

Ampliaciones incluidas: golpe crítico diferenciado, rastro que cambia con la dirección, fragmentación al morir y aura pulsante.

## Pruebas y experimentos

Verifiqué en Godot 4.7.2 el ciclo de vida de los efectos, la orientación de chispas y rastro, el polvo en el aterrizaje, la oclusión con dos pilares, el flash que vuelve a cero y el umbral de disolución que llega a uno. También comprobé que el material del otro muñeco conserva sus valores y que las escenas de combate y MathLab siguen ejecutándose.

Para las comparaciones usé viewports aislados y el renderizador Compatibility. La medida de densidad cuenta píxeles cuyo canal rojo supera 0.23. Las lecturas de iluminación se expresan en una escala de 0 a 255.

| Prueba | Cambio | Hipótesis | Observación |
| --- | --- | --- | --- |
| E1 | Cantidad 16 → 64 | Aumenta la densidad de chispas | A los 0.20 s conté 84 → 307 píxeles brillantes |
| E2 | Vida 0.30 → 1.20 s | La ráfaga larga sigue visible después de la corta | A los 0.55 s conté 0 → 117 píxeles brillantes |
| E3 | Explosividad 0.12 → 0.94 | Las chispas se concentran al principio | A los 0.13 s conté 199 → 514 píxeles brillantes |
| E4 | Velocidad del pulso 3 → 6 rad/s | Aumenta el número de máximos en la misma ventana | Durante unos 3.3 s detecté 2 → 3 máximos |
| E5 | Amplitud UV 0.025 → 0.075 | Las franjas se desplazan más en horizontal | El recorrido horizontal aparente de la cresta pasó de 8 a 23 px |
| E6 | Energía 0.75 → 1.50 | Aumenta el brillo local | El canal rojo en el centro de la luz pasó de 87 a 146 |

Para comprobar la sombra mantuve fijo el punto de medición y moví la fuente al otro lado del oclusor. La lectura del canal rojo pasó de 73 sin interposición a 28 con el obstáculo interpuesto.

## Respuestas de reflexión

1. Un efecto de gameplay cambia reglas o estado, como los puntos de vida. Un VFX comunica ese cambio mediante luz, color, partículas o movimiento.
2. GPUParticles2D permite delegar al GPU sistemas que necesitan más partículas o materiales de proceso. CPUParticles2D es adecuado para sistemas pequeños o cuando conviene una simulación en CPU. Conviene medir en el equipo objetivo.
3. `ParticleProcessMaterial` agrupa cómo nacen y evolucionan las partículas, incluyendo velocidad, gravedad, tamaño, color y curvas.
4. `one_shot` ejecuta una ráfaga por impacto y deja terminar las partículas antes de limpiar el nodo.
5. `UV` indica la coordenada normalizada que el shader usa para muestrear una textura.
6. `TIME` entrega el tiempo al shader. Una función de ese valor puede actualizar cada fragmento sin escribir el uniforme desde GDScript.
7. Si varios enemigos comparten un `ShaderMaterial`, modificar un uniforme afecta a todos. Una copia por instancia permite animarlos de forma independiente.
8. `LightOccluder2D` bloquea luz en el render. `CollisionShape2D` define geometría para colisiones, movimiento y consultas físicas.
9. En la semana 9, seno y tiempo generaban la oscilación de una posición. En el pulso, se aplica la misma oscilación a la intensidad visual.
