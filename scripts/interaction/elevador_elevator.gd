extends Interactable
class_name ServiceElevator

signal activated   # elevador liberado (tocou o som)
signal opened      # animação terminou e o item já foi entregue

enum State { INACTIVE, READY, OPENING, DONE }

@export var reward_item: ItemResource
@export var anim_player: AnimationPlayer
@export var open_animation: StringName = &"open"
@export var alert_sound: AudioStreamPlayer3D
@export var give_item_after_animation := true   # false = entrega o item assim que interage

@export_group("Ativação")
@export var start_active := false        # útil para testar sem precisar do sinal
@export var activate_on_puzzle := ""     # opcional: id de puzzle do NotebookManager que libera o elevador

var state: State = State.INACTIVE

func _ready() -> void:
	prompt_text = "Usar elevador de serviço"
	if reward_item == null:
		push_warning("ServiceElevator sem reward_item: " + str(get_path()))
	if activate_on_puzzle != "":
		NotebookManager.puzzle_solved.connect(_on_puzzle_solved)
	if start_active:
		state = State.READY

func _on_puzzle_solved(puzzle_id: String) -> void:
	if puzzle_id == activate_on_puzzle:
		activate()

# CHAME ISTO (ou conecte um sinal a isto) para liberar o elevador
func activate() -> void:
	if state != State.INACTIVE:
		return
	state = State.READY
	if alert_sound:
		alert_sound.play()
	activated.emit()

func can_interact() -> bool:
	return state == State.READY

func get_actions() -> Array[String]:
	return ["Abrir", "Sair"]

func perform_action(action: String, _manager: InteractionManager) -> bool:
	if action != "Abrir":
		return true   # "Sair"
	state = State.OPENING
	_open()
	return true   # fecha o menu; a animação roda sozinha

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
	if reward_item:
		InventoryManager.add_item(reward_item)   # dispara a label automaticamente

func _finish() -> void:
	state = State.DONE
	opened.emit()
