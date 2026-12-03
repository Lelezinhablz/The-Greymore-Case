extends Node

@export var dialogue: DialogueResource
@export var start_title := "sessao"
@export_file("*.tscn") var next_scene := ""
@export var psychedelic_before_next := false

func _ready() -> void:
	await SceneTransition.fade_in(0.4)     # revela o preto da cena (o balão fica visível)
	DialogueManager.show_dialogue_balloon(dialogue, start_title)
	await DialogueManager.dialogue_ended
	SceneTransition.change_scene(next_scene, psychedelic_before_next)
