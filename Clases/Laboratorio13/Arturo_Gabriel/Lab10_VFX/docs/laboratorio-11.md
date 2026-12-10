# Laboratorio 11 · Arquitectura y composición

Abre `project.godot` en Godot 4.7.2 y pulsa **F5**. **F1** muestra VFX y **F2** muestra IA. Ambas transiciones tienen fundido y la esquina inferior derecha indica la escena activa. Los controles y experimentos de la arena anterior están en [Laboratorio 10](docs/laboratorio-10.md).

## Antes

```mermaid
flowchart LR
    P[Player] --> PM[Estadísticas y cálculo horizontal dentro del script]
    E[PatrolEnemy] --> EM[Velocidad configurada en la escena]
    A[Escena del explorador] --> EH[Overrides de vida y ataque en nodos hijos]
    P --> H[HealthComponent]
    E --> H
    UI[HealthHUD] -->|Ruta exportada en cada arena| H
    HB[Hurtbox] --> FX[VFXActorFeedback]
```

## Después

```mermaid
flowchart LR
    P[Player] --> S[CharacterStats]
    E[PatrolEnemy] --> S
    S --> D[AttackData]
    P --> M[MovementComponent]
    E --> M
    P --> H[HealthComponent]
    E --> H
    H -->|health_changed| UI[HealthHUD]
    B[Binder de la escena] --> UI
    B --> H
    HB[Hurtbox] -->|damage_applied| FX[VFXActorFeedback]
    SF[SceneFlow] -->|active_level_changed| EB[EventBus]
    EB --> N[Indicador de escena]
```

- `core/data` define `CharacterStats`. Las tres plantillas de `resources/characters` contienen vida máxima, locomoción y la referencia al ataque básico. Los componentes conservan los datos de ejecución por instancia.
- `core/components` contiene salud y movimiento. El jugador delega el cálculo horizontal. El patrullero usa la misma velocidad base y conserva sus decisiones de persecución y sensores. La curación emite la cantidad efectivamente recuperada.
- `core/events` publica un solo evento global, el cambio de nivel. Daño, vida, muerte local y VFX conservan señales de sus propios componentes.
- `core/flow` cambia entre las arenas y evita iniciar otra transición durante el fundido. `HealthHUDBinder` conecta la salud del actor con el HUD desde la escena. La interfaz recibe cambios por señal.
- Las ampliaciones incluyen SceneFlow con fundido, un binder de dependencias para el HUD y pruebas automatizadas de los componentes y las escenas.

## Regresión

| Comportamiento | Antes | Después |
| --- | --- | --- |
| Movimiento, salto y aterrizaje | Verificado | Verificado |
| Dash de aproximadamente 0.16 s | Verificado | Verificado |
| Recibir daño, curar y actualizar HUD | Verificado | Verificado |
| Patrulla, persecución y retorno | Verificado | Verificado |
| Daño y muerte del enemigo | Verificado | Verificado |
| Chispas, flash, rastro y disolución | Verificado | Verificado |
| Transición VFX ↔ IA | Arenas ejecutables por separado | Verificada en ambos sentidos con F1 y F2 |
| Datos de plantilla | Valores de actor y overrides por escena | Verificada la inicialización y la independencia de la vida en ejecución |

Puedes repetir el conjunto principal con `godot --headless --path . --script res://tests/refactor_regression.gd` después de importar el proyecto.

## Reflexión

1. Un Resource describe datos que pueden guardarse y compartirse. Un Node vive en un árbol de escena y participa en su ciclo de vida.
2. La plantilla guarda la vida máxima. La vida actual cambia por instancia con golpes, curación y reapariciones.
3. La composición permite reutilizar salud y movimiento en actores con comportamientos diferentes, con un solo contrato que mantener y probar.
4. Una señal local es adecuada cuando emisor y consumidor pertenecen a la misma escena, como el HUD observando la vida del jugador.
5. Un Autoload se justifica cuando el servicio o dato debe existir durante las transiciones entre escenas y tener una responsabilidad definida.
6. Demasiados gestores globales dificultan descubrir el origen de las llamadas y el orden de los cambios. Los contratos locales acotan la búsqueda.
7. Una dependencia explícita aparece en una propiedad tipada, un parámetro o un enlace de escena que se puede inspeccionar y sustituir.
8. Se ejecuta la misma prueba en la base y la versión refactorizada, con entradas y observaciones comparables.
9. Salud, hitboxes, hurtboxes, datos de ataque, movimiento y VFX pueden reutilizarse en otros actores y niveles. La FSM conserva las decisiones propias de cada actor.
