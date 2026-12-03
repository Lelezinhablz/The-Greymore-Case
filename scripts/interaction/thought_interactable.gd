extends Interactable
class_name ThoughtInteractable

@export_multiline var thought := ""

func get_actions() -> Array[String]:
	return ["Olhar", "Sair"]

func perform_action(action: String, manager: InteractionManager) -> bool:
	if action == "Olhar":
		manager.message_requested.emit(thought)
		return false
	return true
