extends SubViewportContainer

func _ready() -> void:
	if GameFlow.phase == GameFlow.Phase.LIGACAO_ANNE:
		await get_tree().create_timer(3.0).timeout
		GameFlow.request_call("anne_1")
