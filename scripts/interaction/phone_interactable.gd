# scripts/interaction/phone_interactable.gd
extends Interactable
class_name PhoneInteractable

signal call_finished(call_id: String)

@export var calls: Array[PhoneCall] = []
@export var ring_sound: AudioStreamPlayer3D   

var _pending: PhoneCall = null

func _ready() -> void:
	prompt_text = "Atender telefone"

func ring(call_id: String) -> void:
	for c in calls:
		if c.id == call_id:
			_pending = c
			if ring_sound:
				ring_sound.play()
			return
	push_warning("Ligação não encontrada: " + call_id)

func can_interact() -> bool:
	return _pending != null          # só dá pra interagir se estiver tocando

func get_actions() -> Array[String]:
	return ["Atender", "Sair"]

func perform_action(action: String, manager: InteractionManager) -> bool:
	if action != "Atender":
		return true
	var call := _pending
	_pending = null
	if ring_sound:
		ring_sound.stop()
	DialogueManager.dialogue_ended.connect(
		func(_r): call_finished.emit(call.id), CONNECT_ONE_SHOT)
	manager.start_dialogue(call.dialogue, call.start)
	return false                     # o manager fecha o menu quando o diálogo acabar
