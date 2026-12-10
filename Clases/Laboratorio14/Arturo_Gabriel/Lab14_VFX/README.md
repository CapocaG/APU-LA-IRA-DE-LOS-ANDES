# Laboratorio 14 · Arena LAN

Abre `project.godot` con Godot 4.7.2 y pulsa **F5**. Desde el menú puedes crear una partida, conectar con un anfitrión o abrir la campaña local de las semanas anteriores.

## Conectar y jugar

1. En la primera instancia escribe un nombre y pulsa **Crear partida**. El puerto predeterminado es **UDP 7000**.
2. En una segunda instancia escribe otro nombre, deja **127.0.0.1** si usas el mismo equipo y pulsa **Conectar**. Puedes abrir la segunda instancia con el ejecutable de Godot y `--path .` desde la carpeta del proyecto.
3. En equipos distintos conectados a la misma red, usa la IP privada del anfitrión y el mismo puerto UDP. En Windows, el anfitrión puede consultar la IP de su adaptador con `ipconfig`.
4. Usa **WASD** para mover al personaje propio. Pulsa **Esc** o **Desconectar** para volver al menú.

## Arquitectura

- `NetworkManager` crea y cierra el transporte ENet, maneja fallos de conexión y valida el registro de cada participante. El servidor asigna un punto libre y permite hasta tres clientes además del anfitrión.
- El menú y `GameLAN` comparten el mismo árbol en cada proceso, por lo que `MultiplayerSpawner` está disponible antes de conectar. Los actores se crean en el servidor y reciben nombre, peer ID, color y punto de aparición.
- `PlayerNet` activa el control y la cámara solo en la instancia dueña del actor. `MultiplayerSynchronizer` replica posición, dirección y el estado visual de reposo o carrera.
- El HUD enseña el rol, el ID de sesión, la lista y el contador de jugadores. El servidor retira al actor de un cliente que sale y los demás clientes vuelven al menú si se cierra el anfitrión.

## Matriz de red

| Caso | Resultado |
| --- | --- |
| N01 · Conectar sin servidor | El intento expiró, se mostró el estado y el menú siguió disponible |
| N02 · Conectar a localhost | Los clientes conectaron al anfitrión y vieron los actores existentes |
| N03 / N04 · Movimiento | Los clientes vieron moverse al anfitrión y el anfitrión vio moverse a los tres clientes |
| N05 · Salida del cliente | El anfitrión retiró su actor y el cliente limpió su arena |
| N06 · Dos equipos físicos | Pendiente de una segunda PC en la misma red |
| N07 · IP o puerto inválidos | El menú rechazó la entrada con un mensaje |
| N08 · Tres clientes a la vez | Cuatro instancias en total, con ID, color y punto de aparición distintos |
| Cierre de anfitrión | Los clientes restantes volvieron al menú de conexión |
| Autoridad y cámara | Cada proceso tuvo un solo actor controlable y una sola cámara activa |

Verificado con procesos independientes de Godot 4.7.2 en el mismo equipo, incluida una ejecución gráfica de anfitrión y cliente. La regresión de la arquitectura de la semana 11 también pasó.

`tests/lan_regression.gd` puede ejecutarse con `--script res://tests/lan_regression.gd -- Host 27387 CARPETA` y en tres procesos más con `ClientA`, `ClientB` y `ClientC`. Usa la misma carpeta de coordinación, vacía, en los cuatro procesos. El rol `missing` prueba entradas inválidas y ausencia de servidor con un puerto libre.

## Reflexión

1. Un peer es un participante de la conexión. Un player es el actor que ese participante controla en la escena.
2. Cada proceso ejecuta su propio motor, render, input y árbol de nodos. La red intercambia los cambios que otros procesos necesitan conocer.
3. ENetMultiplayerPeer crea el transporte UDP y proporciona entrega fiable cuando el mensaje la requiere.
4. 127.0.0.1 apunta al equipo que ejecuta el cliente. Para alcanzar al anfitrión en otro equipo se usa su IP de la red local.
5. `multiplayer.get_unique_id()` devuelve el identificador del participante local durante la sesión. El servidor usa el ID 1.
6. Un solo participante debe procesar la entrada de cada actor para evitar órdenes contradictorias y movimientos duplicados.
7. MultiplayerSpawner replica la creación y eliminación de nodos bajo un padre configurado.
8. MultiplayerSynchronizer replica propiedades elegidas desde la autoridad del nodo hacia otros participantes.
9. Limitar las propiedades evita gastar ancho de banda en cambios redundantes y simplifica la identificación de la autoridad.
10. Un cliente podría enviar movimientos o resultados fuera de las reglas. En una arquitectura competitiva, el servidor valida acciones críticas antes de aceptar sus consecuencias.
