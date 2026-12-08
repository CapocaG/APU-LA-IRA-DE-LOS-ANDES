extends CanvasLayer

@onready var fade_rect: ColorRect = $FadeRect
@onready var level_title: Label = get_node_or_null("LevelTitle")
@onready var video_player: VideoStreamPlayer = get_node_or_null("VideoStreamPlayer")
@onready var epilogue_panel: Panel = $EpiloguePanel
@onready var epilogue_text: Label = $EpiloguePanel/StoryText	

const EPILOGUE_SCENE := "res://scenes/main/victory_final.tscn"
const EPILOGUE_TIMES := [0.5, 6.5, 12.5, 18.5, 24.5]
const EPILOGUE_VIDEO_END := 30.0
const EPILOGUE_FADE_TIME := 0.4
const EPILOGUE_GAP_TIME := 0.4
const EPILOGUE_LINES := [
	"El fragmento de Illapa y la escama de Amaru encontraron su lugar en el altar ancestral.",
	"La tormenta se disipó lentamente, y los primeros rayos de luz iluminaron las montañas.",
	"La aldea encontró de nuevo la calma. Sus caminos volvieron a llenarse de vida.",
	"Kuya regresó junto a los suyos, llevando consigo la esperanza de un nuevo comienzo.",
	"El equilibrio ancestral había sido restaurado. Los Andes volvían a respirar."
]

var epilogue_active := false
var epilogue_line_index := -1
var epilogue_tween: Tween

var is_transitioning: bool = false

func _ready() -> void:
	fade_rect.modulate.a = 0.0
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(level_title):
		level_title.modulate.a = 0.0
	if is_instance_valid(video_player):
		video_player.visible = false
	epilogue_panel.hide()
	
func _process(_delta: float) -> void:
	if not epilogue_active or not video_player.is_playing():
		return
	var video_time := video_player.stream_position
	var next_line := -1
	for index in EPILOGUE_TIMES.size():
		if video_time >= EPILOGUE_TIMES[index]:
			next_line = index
	if next_line == epilogue_line_index:
		return
	epilogue_line_index = next_line
	if next_line < 0:
		return
	_show_epilogue_line(next_line)



func _show_epilogue_line(index: int) -> void:
	if epilogue_tween and epilogue_tween.is_running():
		epilogue_tween.kill()
	epilogue_text.text = EPILOGUE_LINES[index]
	epilogue_panel.modulate.a = 0.0
	epilogue_panel.show()
	var next_start: float = EPILOGUE_TIMES[index + 1] if index + 1 < EPILOGUE_TIMES.size() else EPILOGUE_VIDEO_END
	var hold_time: float = maxf(0.0, next_start - EPILOGUE_TIMES[index] - EPILOGUE_FADE_TIME * 2.0 - EPILOGUE_GAP_TIME)
	epilogue_tween = create_tween()
	epilogue_tween.tween_property(epilogue_panel, "modulate:a", 1.0, EPILOGUE_FADE_TIME)
	epilogue_tween.tween_interval(hold_time)
	epilogue_tween.tween_property(epilogue_panel, "modulate:a", 0.0, EPILOGUE_FADE_TIME)
	epilogue_tween.tween_callback(epilogue_panel.hide)

func change_level(target_path: String, subtitle: String = "Siguiente Zona", video_stream: VideoStream = null) -> void:
	if is_transitioning:
		return
	is_transitioning = true

	# 1. Oscurece la pantalla suavemente
	var fade_in := create_tween()
	fade_in.tween_property(fade_rect, "modulate:a", 1.0, 0.6)
	await fade_in.finished

	# 2. Si asignaste un video (.ogv) y existe el nodo, lo reproduce
	if video_stream != null and is_instance_valid(video_player):
		video_player.stream = video_stream
		video_player.visible = true
		epilogue_active = target_path == EPILOGUE_SCENE
		epilogue_line_index = -1
		epilogue_panel.hide()
		video_player.play()
		await video_player.finished
		epilogue_active = false
		if epilogue_tween and epilogue_tween.is_running():
			epilogue_tween.kill()
		epilogue_panel.hide()
		video_player.visible = false
	elif is_instance_valid(level_title):
		# Muestra el título del capítulo con efecto de aparición
		level_title.text = subtitle
		var text_in := create_tween()
		text_in.tween_property(level_title, "modulate:a", 1.0, 0.5)
		await text_in.finished
		await get_tree().create_timer(1.4).timeout
		var text_out := create_tween()
		text_out.tween_property(level_title, "modulate:a", 0.0, 0.4)
		await text_out.finished

	# 3. Carga el siguiente nivel
	get_tree().change_scene_to_file(target_path)
	await get_tree().process_frame

	# 4. Revela el nuevo nivel
	var fade_out := create_tween()
	fade_out.tween_property(fade_rect, "modulate:a", 0.0, 0.7)
	await fade_out.finished

	is_transitioning = false
