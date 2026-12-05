extends Interactable
class_name ServiceElevator

signal activated   
signal opened      

enum ElevatorState { INACTIVE, READY, OPENING, DONE }

@export var reward_items: Array[ItemResource] = []
@export var anim_player: AnimationPlayer
@export var open_animation: StringName = &"open"
@export var alert_sound: AudioStreamPlayer3D
@export var give_item_after_animation := true   # false = entrega o item assim que interage
@export var look_camera: Camera3D

@export_group("Ativação")
@export var start_active := false        # testar sem precisar do sinal
@export var activate_on_puzzle := ""     # opcional: id de puzzle do NotebookManager que libera o elevador

var state: ElevatorState = ElevatorState.INACTIVE

func _ready() -> void:
	add_to_group("service_elevator")
	prompt_text = "Usar elevador de serviço"
	prompt_text = "Usar elevador de serviço"
	if reward_items.is_empty():
		push_warning("ServiceElevator sem reward_items: " + str(get_path()))
	if activate_on_puzzle != "":
		NotebookManager.puzzle_solved.connect(_on_puzzle_solved)
	if start_active:
		state = ElevatorState.READY

func _on_puzzle_solved(puzzle_id: String) -> void:
	if puzzle_id == activate_on_puzzle:
		activate()

func activate() -> void:
	if state != ElevatorState.INACTIVE:
		return
	state = ElevatorState.READY
	if alert_sound:
		alert_sound.play()
	activated.emit()

func can_interact() -> bool:
	return state == ElevatorState.READY

func get_actions() -> Array[String]:
	return ["Abrir", "Sair"]

func perform_action(action: String, _manager: InteractionManager) -> bool:
	if action != "Abrir":
		return true   # "Sair"
	state = ElevatorState.OPENING
	_open()
	return true   # fecha o menu

func _open() -> void:
	if anim_player == null or not anim_player.has_animation(open_animation):
		push_warning("ServiceElevator: animação '%s' não encontrada." % open_animation)
		_give_reward()
		_finish()
		return
	if not give_item_after_animation:
		_give_reward()
	anim_player.animation_finished.connect(_on_animation_finished)
	anim_player.play(open_animation)

func _on_animation_finished(anim_name: StringName) -> void:
	if anim_name != open_animation:
		return
	anim_player.animation_finished.disconnect(_on_animation_finished)
	if give_item_after_animation:
		_give_reward()
	_finish()

func _give_reward() -> void:
	for item in reward_items:
		if item:
			InventoryManager.add_item(item)  

func _finish() -> void:
	state = ElevatorState.DONE
	opened.emit()
	GameFlow.on_elevator_opened()
