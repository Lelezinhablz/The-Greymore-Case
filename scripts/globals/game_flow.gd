extends Node

enum Phase { LIGACAO_ANNE, EXPLORANDO, INDO_AO_PSIQUIATRA, SESSAO, VOLTOU }
signal phase_changed(new_phase: Phase)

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

# Trava o player, toca o diálogo e libera
func play_cutscene_dialogue(res: DialogueResource, title: String) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	var cs := p.state_machine.get_node("CutsceneState") as CutsceneState
	p.state_machine.change_state(cs)
	DialogueManager.show_dialogue_balloon(res, title)
	await DialogueManager.dialogue_ended
	cs.release()
