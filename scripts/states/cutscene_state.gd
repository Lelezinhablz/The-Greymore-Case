extends State
class_name CutsceneState

@export var player: CharacterBody3D
@export var idle_state: State
@export var anim_player: AnimationPlayer

func enter_state() -> void:
	anim_player.play("idle", 0.3)

func physics_update(_d: float) -> void:
	player.velocity.x = 0
	player.velocity.z = 0

func release() -> void:
	switch_state.emit(idle_state)
