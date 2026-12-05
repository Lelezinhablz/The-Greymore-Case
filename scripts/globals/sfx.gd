extends Node

const SOUNDS := {
	"porta": preload("res://assets/audio/sfx/door.ogg"),
	"sofa": preload("res://assets/audio/sfx/sofazinho.mp3"),
	"rugido": preload("res://assets/audio/sfx/rugido2.wav"),
	"passos": preload("res://assets/audio/sfx/passospesados.wav"),
	"respiracao": preload("res://assets/audio/sfx/breathing tired.wav"),
	"caneta": preload("res://assets/audio/sfx/canetando.wav"),
	"zumbido": preload("res://assets/audio/sfx/zumbido.mp3"),
	"item": preload("res://assets/audio/sfx/heal1.mp3"), #sonzinho de ganahr item
	"tiro": preload("res://assets/audio/sfx/gun_shoot.wav"),
	}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func play(sound_name: String, volume_db := 0.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = SOUNDS[sound_name]
	p.volume_db = volume_db
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	return p

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func stop_all() -> void:
	for c in get_children():
		c.queue_free()
