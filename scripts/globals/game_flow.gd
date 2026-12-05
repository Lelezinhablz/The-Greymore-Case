extends Node

enum Phase { LIGACAO_ANNE, EXPLORANDO, ELEVADOR, MONTANDO_QUADRO, INDO_AO_PSIQUIATRA, SESSAO, DEPARTAMENTO, VOLTOU }
signal phase_changed(new_phase: Phase)
signal call_requested(call_id: String)
signal call_finished(call_id: String)

const PENSAMENTOS := preload("res://dialogues/kieran_pensamentos.dialogue")
const CHAVE_ITEM := preload("res://Resource/chavededo.tres")          # novo item (ver item 5)
const APARTAMENTO_SCENE := "res://scenes/apartamento.tscn"            # <-- AJUSTE


var pending_calls: Array[String] = []
var phase: Phase = Phase.LIGACAO_ANNE
var flags := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	NotebookManager.puzzle_solved.connect(_on_puzzle_solved)

func set_phase(p: Phase) -> void:
	phase = p
	phase_changed.emit(p)

# ---------- ligações ----------
func request_call(call_id: String) -> void:
	if pending_calls.has(call_id):
		return
	pending_calls.append(call_id)
	call_requested.emit(call_id)

func _on_call_finished(call_id: String) -> void:
	call_finished.emit(call_id)
	if call_id == "anne_1":
		set_phase(Phase.EXPLORANDO)
		await get_tree().create_timer(0.5).timeout
		flags["pensou_quadro"] = true
		await play_cutscene_dialogue(PENSAMENTOS, "ir_ao_quadro")

# ---------- 2) primeira vez que o jogador fecha o quadro ----------
func on_board_viewed() -> void:
	if phase != Phase.EXPLORANDO:
		return
	if not flags.get("pensou_quadro", false) or flags.get("alerta_elevador", false):
		return
	flags["alerta_elevador"] = true
	await get_tree().create_timer(0.5).timeout
	set_phase(Phase.ELEVADOR)
	await _elevator_alert()

func _elevator_alert() -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	var cs := p.state_machine.get_node("CutsceneState") as CutsceneState
	p.state_machine.change_state(cs)

	var elevator := get_tree().get_first_node_in_group("service_elevator") as ServiceElevator
	var prev_cam := get_viewport().get_camera_3d()
	if elevator:
		elevator.activate()                       # toca o som e libera a interação
		if elevator.look_camera:
			elevator.look_camera.make_current()   # ele "olha" para o elevador
	await get_tree().create_timer(2.0).timeout

	DialogueManager.show_dialogue_balloon(PENSAMENTOS, "ouviu_elevador")
	await DialogueManager.dialogue_ended

	if is_instance_valid(prev_cam):
		prev_cam.make_current()
	cs.release()

# ---------- 3) elevador terminou de abrir (chamado pelo ServiceElevator) ----------
func on_elevator_opened() -> void:
	if phase != Phase.ELEVADOR:
		return
	set_phase(Phase.MONTANDO_QUADRO)
	await get_tree().create_timer(0.5).timeout
	await play_cutscene_dialogue(PENSAMENTOS, "chegou_dedo")

# ---------- puzzles ----------
func _on_puzzle_solved(id: String) -> void:
	match id:
		"caso_01":      # 4) quadro resolvido -> psiquiatra
			if phase != Phase.MONTANDO_QUADRO:
				return
			await _wait_ui_closed()
			await get_tree().create_timer(0.8).timeout
			set_phase(Phase.INDO_AO_PSIQUIATRA)
			await play_cutscene_dialogue(PENSAMENTOS, "hora_psiquiatra")
		"tres_faces":   # 6) caixa resolvida -> volta ao apartamento
			if phase != Phase.DEPARTAMENTO:
				return
			await _wait_ui_closed()
			await get_tree().create_timer(0.8).timeout
			set_phase(Phase.VOLTOU)
			ShaderTransition.change_scene(APARTAMENTO_SCENE)

func _wait_ui_closed() -> void:
	while NotebookManager.ui_open:
		await get_tree().process_frame

# ---------- 5) departamento: o dedo vira chave ----------
func transformar_dedo() -> void:
	if flags.get("dedo_virou_chave", false):
		return
	flags["dedo_virou_chave"] = true
	InventoryManager.remover_item_por_nome("Dedo")
	InventoryManager.add_item(CHAVE_ITEM, true)
	ItemToast.show_message("O dedo se transformou em uma chave")

# ---------- cutscene ----------
func play_cutscene_dialogue(res: DialogueResource, title: String) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	var cs := p.state_machine.get_node("CutsceneState") as CutsceneState
	p.state_machine.change_state(cs)
	DialogueManager.show_dialogue_balloon(res, title)
	await DialogueManager.dialogue_ended
	cs.release()
