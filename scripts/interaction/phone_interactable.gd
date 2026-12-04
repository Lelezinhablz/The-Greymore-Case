extends Interactable
class_name PhoneInteractable

@export var calls: Array[PhoneCall] = []
@export var ring_sound: AudioStreamPlayer3D

var _pending: PhoneCall = null     # ligação tocando agora

func _ready() -> void:
	prompt_text = "Atender telefone"
	GameFlow.call_requested.connect(_try_ring_next)
	_try_ring_next()               # pega ligações pedidas antes da cena carregar

func _try_ring_next(_id := "") -> void:
	print("[Phone] tentando tocar. pending=", _pending, " fila=", GameFlow.pending_calls, " calls=", calls.size())
	if _pending != null or GameFlow.pending_calls.is_empty():
		return
	var id: String = GameFlow.pending_calls[0]
	for c in calls:
		if c.id == id:
			_pending = c
			print("[Phone] tocando, ring_sound = ", ring_sound)
			if ring_sound:
				ring_sound.play()
			return
	push_warning("Ligação não encontrada no telefone: " + id)
	GameFlow.pending_calls.pop_front()   # descarta para não travar a fila

func can_interact() -> bool:
	return _pending != null

func get_actions() -> Array[String]:
	return ["Atender", "Sair"]

func perform_action(action: String, manager: InteractionManager) -> bool:
	if action != "Atender":
		return true
	var call := _pending
	_pending = null
	GameFlow.pending_calls.erase(call.id)
	if ring_sound:
		ring_sound.stop()
	DialogueManager.dialogue_ended.connect(func(_r):
		GameFlow._on_call_finished(call.id)
		_try_ring_next()               # se tiver outra na fila, toca em seguida
	, CONNECT_ONE_SHOT)
	manager.start_dialogue(call.dialogue, call.start)
	return false
