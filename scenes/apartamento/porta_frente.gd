extends Interactable
class_name FrontDoor

@export_file("*.tscn") var next_scene := ""

func _ready() -> void:
	prompt_text = "Abrir porta"

func get_actions() -> Array[String]:
	return ["Abrir", "Sair"]

func perform_action(action: String, manager: InteractionManager) -> bool:
	if action != "Abrir":
		return true
	if GameFlow.phase != GameFlow.Phase.INDO_AO_PSIQUIATRA:
		manager.message_requested.emit("Ainda não. Preciso entender o que está acontecendo.")
		return false
	GameFlow.set_phase(GameFlow.Phase.SESSAO)
	_go()
	return true

func _go() -> void:
	await SceneTransition.fade_out(0.6)          # tela preta
	Sfx.play("porta")                            # som de porta abrindo
	await SceneTransition.show_text("Consultório do Dr. ...\nTarde", 3.0)
	await SceneTransition.change_scene(next_scene)
