extends Interactable
class_name PortaFrente

@export_file("*.tscn") var next_scene := ""   # cena do consultório

func _ready() -> void:
	prompt_text = "Sair"

func can_interact() -> bool:
	print("[Porta] fase = ", GameFlow.phase)   # remova depois de testar
	return GameFlow.phase == GameFlow.Phase.INDO_AO_PSIQUIATRA

func get_actions() -> Array[String]:
	return ["Abrir", "Sair"]

func perform_action(action: String, _manager: InteractionManager) -> bool:
	if action != "Abrir":
		return true
	GameFlow.set_phase(GameFlow.Phase.SESSAO)
	Sfx.play("porta")
	ShaderTransition.change_scene(next_scene)
	return true
