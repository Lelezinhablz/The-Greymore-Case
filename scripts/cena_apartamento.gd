extends SubViewportContainer

@export var escritorio_trigger: Area3D   # o Trigger dentro de CameraEscritorio

func _ready() -> void:
	match GameFlow.phase:
		GameFlow.Phase.LIGACAO_ANNE:
			await get_tree().create_timer(3.0).timeout
			GameFlow.request_call("anne_1")
		GameFlow.Phase.VOLTOU:
			if escritorio_trigger:
				escritorio_trigger.body_exited.connect(_on_saiu_escritorio)
			else:
				push_warning("cena_apartamento: escritorio_trigger não atribuído")

func _on_saiu_escritorio(body: Node3D) -> void:
	if body is Player:
		escritorio_trigger.body_exited.disconnect(_on_saiu_escritorio)
		GameFlow.request_call("anne_2")
