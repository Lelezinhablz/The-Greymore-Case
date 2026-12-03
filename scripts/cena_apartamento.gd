extends SubViewportContainer

@onready var phone: PhoneInteractable = $SubViewport/telefone

func _ready() -> void:
	phone.call_finished.connect(_on_call_finished)
	match GameFlow.phase:
		GameFlow.Phase.LIGACAO_ANNE:
			await get_tree().create_timer(3.0).timeout
			phone.ring("anne_1")
		GameFlow.Phase.VOLTOU:                  # depois da sessão
			await get_tree().create_timer(2.0).timeout
			phone.ring("anne_2")

func _on_call_finished(id: String) -> void:
	if id == "anne_1":
		GameFlow.set_phase(GameFlow.Phase.EXPLORANDO)
