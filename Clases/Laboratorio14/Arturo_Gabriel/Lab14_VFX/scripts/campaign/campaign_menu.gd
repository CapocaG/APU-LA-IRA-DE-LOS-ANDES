extends Control

var resume_data: Dictionary
var busy := false

func _ready() -> void:
	if has_node("Network"):
		$Network.pressed.connect(func(): SceneFlow.go_to(&"network"))
	$NewGame.pressed.connect(_new_game)
	$Continue.pressed.connect(_continue)
	$Delete.pressed.connect($ConfirmDelete.popup_centered)
	$ConfirmDelete.confirmed.connect(_delete)
	_refresh()

func _refresh() -> void:
	resume_data = SaveManager.read_progress()
	$Continue.disabled = resume_data.is_empty()
	$Delete.disabled = not SaveManager.has_files()
	if resume_data.is_empty():
		$Status.text = "El archivo de guardado no es válido." if SaveManager.has_files() else "Todavía no hay una partida guardada."
	else:
		var level := LevelCatalog.find(StringName(resume_data.level_id))
		$Status.text = "%s  ·  %d puntos" % [level.title, int(resume_data.score)]
		if resume_data.completed:
			$Status.text = "Campaña completada  ·  %d puntos" % int(resume_data.score)

func _new_game() -> void:
	if busy:
		return
	busy = true
	GameState.new_run()
	if not SaveManager.save_game():
		$Status.text = "No se pudo iniciar un guardado."
		busy = false
		return
	await SceneFlow.go_to(GameState.level_id)

func _continue() -> void:
	if busy:
		return
	_refresh()
	if resume_data.is_empty():
		return
	busy = true
	GameState.apply(resume_data)
	await SceneFlow.go_to(GameState.level_id)

func _delete() -> void:
	if busy:
		return
	if SaveManager.delete_save():
		GameState.new_run()
		_refresh()
		$Status.text = "Partida borrada."
	else:
		$Status.text = "No se pudo borrar la partida."
