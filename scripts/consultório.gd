extends Node

@export var dialogue: DialogueResource
@export var start_title := "sessao"
@export_file("*.tscn") var next_scene := ""
@export var psychedelic_before_next := false

func _ready() -> void:
	await get_tree().create_timer(0.6).timeout
	DialogueManager.show_dialogue_balloon(dialogue, start_title)
	await DialogueManager.dialogue_ended
	GameFlow.set_phase(GameFlow.Phase.VOLTOU)   # sem isso a ligação anne_2 nunca toca
	SceneTransition.change_scene(next_scene, psychedelic_before_next)
