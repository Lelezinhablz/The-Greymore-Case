# NotebookManager.gd  (AUTOLOAD)
# Guarda pistas coletadas e o estado dos puzzles.
extends Node

signal clue_added(id: String)
signal puzzle_solved(puzzle_id: String)

const DEFAULT_UNKNOWN_IMAGE := "uid://coaohr6auqjfa"
# Banco de pistas: id -> título/texto.
const CLUES := {
	"arma_crime1": {
		"title": "A arma do crime",
		"text": "A arma que foi usada pelo assassino",
		"image_found": "uid://bsv8fui44exu3",
		"image_unknown": "uid://cx1l70yfdrijx",
	}, 
	"assassino1": {
		"title": "Assassino",
		"text": "O desgraçado que o matou",
		"image_found": "uid://cgbqj0eymqhjd",
		"image_unknown": "uid://wio2im88p8by",
	},
}

var ui_open := false                # true enquanto quadro/tabuleta estiver aberto (bloqueia o inventário)
var collected: Array[String] = []   # ids, na ordem em que foram coletados
var _state: Dictionary = {}         # puzzle_id -> { chave: valor }
var _solved: Dictionary = {}        # puzzle_id -> true


func collect_clue(id: String) -> bool:
	if not CLUES.has(id):
		push_warning("Pista desconhecida: " + id)
		return false
	if collected.has(id):
		return false
	collected.append(id)
	print("[Notebook] pista coletada: ", id)
	clue_added.emit(id)
	return true

func has_clue(id: String) -> bool:
	return collected.has(id)

# found = true  -> image_found   (pista encaixada/descoberta)
# found = false -> image_unknown (pista ainda não encaixada)
func get_clue_image(id: String, found: bool) -> Texture2D:
	var data: Dictionary = CLUES.get(id, {})
	var path: String
	if found:
		path = data.get("image_found", "")
	else:
		path = data.get("image_unknown", DEFAULT_UNKNOWN_IMAGE)
	if path != "" and ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null

func get_clue(id: String) -> Dictionary:
	return CLUES.get(id, {})

# --- estado genérico dos puzzles (para reabrir a UI e continuar de onde parou)
func get_state(puzzle_id: String, key: String, default: Variant = null) -> Variant:
	return _state.get(puzzle_id, {}).get(key, default)

func set_state(puzzle_id: String, key: String, value: Variant) -> void:
	if not _state.has(puzzle_id):
		_state[puzzle_id] = {}
	_state[puzzle_id][key] = value

func mark_solved(puzzle_id: String) -> void:
	_solved[puzzle_id] = true
	puzzle_solved.emit(puzzle_id)

func is_solved(puzzle_id: String) -> bool:
	return _solved.get(puzzle_id, false)

# ---------- ATALHOS DE TESTE (só em debug) - remova depois ----------
# F1 = coleta "mordomo_porta" | F2 = coleta "carro_preto"
func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F1:
			collect_clue("mordomo_porta")
		elif event.keycode == KEY_F2:
			collect_clue("carro_preto")
