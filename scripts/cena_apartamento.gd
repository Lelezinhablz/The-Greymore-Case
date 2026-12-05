extends SubViewportContainer

func _ready() -> void:
	match GameFlow.phase:
		GameFlow.Phase.LIGACAO_ANNE:
			await get_tree().create_timer(3.0).timeout
			GameFlow.request_call("anne_1")
		#GameFlow.Phase.VOLTOU:                  # depois da sessão
			#await get_tree().create_timer(2.0).timeout
			#GameFlow.request_call("anne_2")
