extends PuzzleInteractable
class_name CaixaInteractable

func can_interact() -> bool:
	return GameFlow.phase == GameFlow.Phase.DEPARTAMENTO \
		and get_tree().get_nodes_in_group("enemies").is_empty()

func perform_action(action: String, manager: InteractionManager) -> bool:
	if action == "Examinar":
		GameFlow.transformar_dedo()
	return super.perform_action(action, manager)
