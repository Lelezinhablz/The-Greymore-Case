extends Area3D
class_name Interactable

@export var prompt_text: String = "Examinar"

func get_actions() -> Array[String]:
	return ["Sair"]


func perform_action(_action: String, _manager: InteractionManager) -> bool:
	return true

func can_interact() -> bool:
	return true
