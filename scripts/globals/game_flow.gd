extends Node

enum Phase { LIGACAO_ANNE, EXPLORANDO, INDO_AO_PSIQUIATRA, SESSAO, VOLTOU }
signal phase_changed(new_phase: Phase)
signal call_requested(call_id: String)
signal call_finished(call_id: String)

var pending_calls: Array[String] = []    # ligações esperando para tocar

var phase: Phase = Phase.LIGACAO_ANNE
var flags := {}      # para lembrar coisas entre cenas (ex.: item já pego)

const PENSAMENTOS := preload("res://dialogues/kieran_pensamentos.dialogue")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	NotebookManager.puzzle_solved.connect(_on_puzzle_solved)

func set_phase(p: Phase) -> void:
	phase = p
	phase_changed.emit(p)

func _on_puzzle_solved(id: String) -> void:
	if id != "caso_01" or phase != Phase.EXPLORANDO:
		return
	while NotebookManager.ui_open:               # espera fechar o quadro
		await get_tree().process_frame
	await get_tree().create_timer(0.8).timeout
	set_phase(Phase.INDO_AO_PSIQUIATRA)
	await play_cutscene_dialogue(PENSAMENTOS, "hora_psiquiatra")


# QUALQUER script chama isto para fazer o telefone tocar
func request_call(call_id: String) -> void:
	if pending_calls.has(call_id):
		return
	pending_calls.append(call_id)
	call_requested.emit(call_id)

func _on_call_finished(call_id: String) -> void:
	call_finished.emit(call_id)
	if call_id == "anne_1":
		set_phase(Phase.EXPLORANDO)
		await get_tree().create_timer(0.5).timeout   # deixa o InteractionManager fechar o menu antes
		flags["pensou_quadro"] = true
		await play_cutscene_dialogue(PENSAMENTOS, "ir_ao_quadro")

# chamado pelo quadro quando o jogador o fecha
func on_board_viewed() -> void:
	if phase != Phase.EXPLORANDO:
		return
	if not flags.get("pensou_quadro", false) or flags.get("pensou_psiquiatra", false):
		return
	flags["pensou_psiquiatra"] = true
	await get_tree().create_timer(0.5).timeout
	set_phase(Phase.INDO_AO_PSIQUIATRA)
	await play_cutscene_dialogue(PENSAMENTOS, "hora_psiquiatra")

# Trava o player, toca o diálogo e libera
func play_cutscene_dialogue(res: DialogueResource, title: String) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	var cs := p.state_machine.get_node("CutsceneState") as CutsceneState
	p.state_machine.change_state(cs)
	DialogueManager.show_dialogue_balloon(res, title)
	await DialogueManager.dialogue_ended
	cs.release()
