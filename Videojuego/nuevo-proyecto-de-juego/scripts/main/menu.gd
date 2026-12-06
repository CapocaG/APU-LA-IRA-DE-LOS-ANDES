extends Control

const COLOR_FOCUS := Color(1.0, 0.83, 0.48)
const COLOR_DISABLED := Color(0.63, 0.63, 0.63, 0.72)

@onready var fondo: Node2D = $backgroundMenu
@onready var logo: TextureRect = $TextureRect
@onready var botones: Array[TextureButton] = [
	$VBoxContainer/NuevoJuego,
	$VBoxContainer/Continuar,
	$VBoxContainer/LAN,
	$VBoxContainer/Opciones,
	$VBoxContainer/Salir,
]
@onready var btn_continuar: TextureButton = $VBoxContainer/Continuar
@onready var sonido_jugar: AudioStreamPlayer = $AudioJugar
var animaciones_botones: Dictionary[TextureButton, Tween] = {}

signal nuevo_juego_pressed(origin: String)
signal continuar_pressed(origin: String)
signal opciones_pressed(origin: String)
signal salir_pressed(origin: String)
signal lan_pressed(origin: String)

func _ready() -> void:
	preload("res://scripts/ui/options_panel.gd").apply_saved_settings()
	btn_continuar.disabled = not SaveManager.has_save()
	if btn_continuar.disabled:
		btn_continuar.self_modulate = COLOR_DISABLED
		btn_continuar.get_node("Label").modulate = COLOR_DISABLED

	var navegables: Array[TextureButton] = []
	for boton in botones:
		boton.mouse_entered.connect(_animar_boton.bind(boton))
		boton.mouse_exited.connect(_animar_boton.bind(boton))
		boton.focus_entered.connect(_animar_boton.bind(boton))
		boton.focus_exited.connect(_animar_boton.bind(boton))
		if not boton.disabled:
			navegables.append(boton)

	for i in navegables.size():
		var boton := navegables[i]
		var anterior := navegables[posmod(i - 1, navegables.size())]
		var siguiente := navegables[(i + 1) % navegables.size()]
		boton.focus_neighbor_top = boton.get_path_to(anterior)
		boton.focus_neighbor_bottom = boton.get_path_to(siguiente)

	fondo.position = size * 0.5 + Vector2(48, -8)
	_animar_entrada()
	visibility_changed.connect(_restaurar_foco)
	_restaurar_foco()

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var mitad := size * 0.5
	var cursor := (get_local_mouse_position() - mitad).clamp(-mitad, mitad)
	var destino := mitad + Vector2(48, -8) - cursor * 0.022
	fondo.position = fondo.position.lerp(destino, 1.0 - exp(-delta * 5.0))

func _restaurar_foco() -> void:
	if is_visible_in_tree():
		botones[0].grab_focus()

func _animar_entrada() -> void:
	logo.modulate.a = 0.0
	var destino := logo.position.y
	logo.position.y -= 15.0
	var entrada := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	entrada.tween_property(logo, "modulate:a", 1.0, 0.5)
	entrada.tween_property(logo, "position:y", destino, 0.5)
	for i in botones.size():
		var boton := botones[i]
		boton.modulate.a = 0.0
		entrada.tween_property(boton, "modulate:a", 1.0, 0.32).set_delay(0.12 + i * 0.07)

func _animar_boton(boton: TextureButton) -> void:
	if boton.disabled:
		return
	if animaciones_botones.has(boton):
		animaciones_botones[boton].kill()
	var activo := boton.has_focus() or boton.is_hovered()
	# El contenedor asigna el tamaño de cada botón antes del primer cuadro.
	boton.pivot_offset = boton.size * 0.5
	var efecto := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	efecto.tween_property(boton, "scale", Vector2.ONE * (1.05 if activo else 1.0), 0.16)
	efecto.tween_property(boton.get_node("Label"), "self_modulate", COLOR_FOCUS if activo else Color.WHITE, 0.16)
	animaciones_botones[boton] = efecto

func _on_nuevo_juego_pressed() -> void:
	botones[0].disabled = true
	if is_instance_valid(sonido_jugar) and sonido_jugar.stream:
		sonido_jugar.play()
		await sonido_jugar.finished
	nuevo_juego_pressed.emit("menu")
	botones[0].disabled = false

func _on_continuar_pressed() -> void:
	continuar_pressed.emit("menu")

func _on_opciones_pressed() -> void:
	opciones_pressed.emit("menu")

func _on_salir_pressed() -> void:
	salir_pressed.emit("menu")

func _on_lan_pressed() -> void:
	lan_pressed.emit("menu")
