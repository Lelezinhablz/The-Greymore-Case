extends Node

enum Phase { LIGACAO_ANNE, EXPLORANDO, AGUARDANDO_ANNE2, ELEVADOR, MONTANDO_QUADRO, INDO_AO_PSIQUIATRA, SESSAO, DEPARTAMENTO, VOLTOU }
signal phase_changed(new_phase: Phase)
signal call_requested(call_id: String)
signal call_finished(call_id: String)

const PENSAMENTOS := preload("res://dialogues/kieran_pensamentos.dialogue")
const CHAVE_ITEM := preload("res://Resource/chavededo.tres")
const ARQUIVOS_ITEM := preload("res://Resource/arquivos1.tres")
const DEDO_ITEM := preload("res://Resource/dedo.tres")
const APARTAMENTO_SCENE := "res://scenes/apartamento/cena_apartamento.tscn"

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
	match call_id:
		"anne_1":
			set_phase(Phase.EXPLORANDO)
			await get_tree().create_timer(0.5).timeout
			await play_cutscene_dialogue(PENSAMENTOS, "ir_ao_quadro")
		"anne_2":
			set_phase(Phase.ELEVADOR)
			await get_tree().create_timer(2.0).timeout
			var elevator := get_tree().get_first_node_in_group("service_elevator") as ServiceElevator
			if elevator:
				elevator.activate()   # toca o alert_sound e libera a interação

# ---------- quadro: ao fechar pela 1ª vez, o telefone toca ----------
func on_board_viewed() -> void:
	if phase != Phase.EXPLORANDO:
		return
	set_phase(Phase.AGUARDANDO_ANNE2)
	await get_tree().create_timer(2.0).timeout
	request_call("anne_2")

# ---------- elevador terminou de abrir (chamado pelo ServiceElevator) ----------
func on_elevator_opened() -> void:
	if phase != Phase.ELEVADOR:
		return
	set_phase(Phase.MONTANDO_QUADRO)
	await get_tree().create_timer(0.5).timeout
	await play_cutscene_dialogue(PENSAMENTOS, "elevador_aberto")

# chamadas pelo .dialogue (do GameFlow.dar_arquivos())
func dar_arquivos() -> void:
	InventoryManager.add_item(ARQUIVOS_ITEM)   # não-silencioso: toast + som

func dar_dedo() -> void:
	InventoryManager.add_item(DEDO_ITEM)

# ---------- puzzles ----------
func _on_puzzle_solved(id: String) -> void:
	match id:
		"caso_01":      # quadro resolvido -> psiquiatra
			if phase != Phase.MONTANDO_QUADRO:
				return
			await _wait_ui_closed()
			await get_tree().create_timer(0.8).timeout
			set_phase(Phase.INDO_AO_PSIQUIATRA)
			await play_cutscene_dialogue(PENSAMENTOS, "dor_de_cabeca")
		"tres_faces":   # caixa resolvida -> volta ao apartamento
			if phase != Phase.DEPARTAMENTO:
				return
			await _wait_ui_closed()
			await get_tree().create_timer(0.8).timeout
			set_phase(Phase.VOLTOU)
			ShaderTransition.change_scene(APARTAMENTO_SCENE)

func _wait_ui_closed() -> void:
	while NotebookManager.ui_open:
		await get_tree().process_frame

# ---------- departamento: a caixa entrega a chave ----------
func transformar_dedo() -> void:
	if flags.get("dedo_virou_chave", false):
		return
	flags["dedo_virou_chave"] = true
	InventoryManager.add_item(CHAVE_ITEM)   # toast + som

# ---------- cutscene ----------
func play_cutscene_dialogue(res: DialogueResource, title: String) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	var cs := p.state_machine.get_node("CutsceneState") as CutsceneState
	p.state_machine.change_state(cs)
	DialogueManager.show_dialogue_balloon(res, title)
	await DialogueManager.dialogue_ended
	cs.release()
