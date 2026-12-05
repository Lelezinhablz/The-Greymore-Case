extends CanvasLayer

const UNLOCK_PREFIX := "unlock_"
const UNLOCK_COLOR := Color(1.0, 0.85, 0.1) #corzinha desbloqueaer dialogo
const TYPE_SPEED := 0.035
const TYPE_SOUND := preload("res://assets/audio/sfx/teclas/typing4.wav")


## A basic dialogue balloon for use with Dialogue Manager.

var _pending_unlock_texts: Array[String] = []
var _prev_mouse_mode: Input.MouseMode = Input.mouse_mode
var _clue_regex := RegEx.create_from_string("\\[url=([^\\]]+)\\]")
var _lock_regex := RegEx.create_from_string("^<([A-Za-z0-9_]+)>\\s*")
@onready var portrait: TextureRect = %Portrait

var portraits := {
	"ANNE": preload("res://assets/portraits/anna.png"),
	"KIERAN": preload("res://assets/portraits/kieran.png"),
	"???": preload("res://assets/portraits/interrogacao.png"),
}


@export var type_sound_every := 2 
## The dialogue resource
@export var dialogue_resource: DialogueResource

## Start from a given cue when using balloon as a [Node] in a scene.
@export var start_from_cue: String = ""

## If running as a [Node] in a scene then auto start the dialogue.
@export var auto_start: bool = false

## If all other input is blocked as long as dialogue is shown.
@export var will_block_other_input: bool = true

## The action to use for advancing the dialogue
@export var next_action: StringName = &"ui_accept"

## The action to use to skip typing the dialogue
@export var skip_action: StringName = &"ui_cancel"

## A sound player for voice lines (if they exist).
@onready var audio_stream_player: AudioStreamPlayer = %AudioStreamPlayer

var _type_player: AudioStreamPlayer
## Temporary game states
var temporary_game_states: Array = []

## See if we are waiting for the player
var is_waiting_for_input: bool = false

## See if we are running a long mutation and should hide the balloon
var will_hide_balloon: bool = false

## A dictionary to store any ephemeral variables
var locals: Dictionary = {}

var _locale: String = TranslationServer.get_locale()

## The current line
var dialogue_line: DialogueLine:
	set(value):
		if value:
			dialogue_line = value
			apply_dialogue_line()
		else:
			# The dialogue has finished so close the balloon
			if owner == null:
				queue_free()
			else:
				hide()
	get:
		return dialogue_line

## A cooldown timer for delaying the balloon hide when encountering a mutation.
var mutation_cooldown: Timer = Timer.new()

## The base balloon anchor
@onready var balloon: Control = %Balloon

## The label showing the name of the currently speaking character
@onready var character_label: RichTextLabel = %CharacterLabel

## The label showing the currently spoken dialogue
@onready var dialogue_label: DialogueLabel = %DialogueLabel

## The menu of responses
@onready var responses_menu: DialogueResponsesMenu = %ResponsesMenu

## Indicator to show that player can progress dialogue.
@onready var progress: Polygon2D = %Progress


func _ready() -> void:
	balloon.hide()
	Engine.get_singleton("DialogueManager").mutated.connect(_on_mutated)

	# --- pistas clicáveis ---
	# O label NÃO pode roubar o foco do teclado (senão o balão para de avançar com Enter)
	dialogue_label.focus_mode = Control.FOCUS_NONE
	dialogue_label.meta_underlined = true
	dialogue_label.meta_clicked.connect(_on_clue_clicked)
	responses_menu.hide_failed_responses = true   # opção bloqueada fica escondida

	_type_player = AudioStreamPlayer.new()
	_type_player.stream = TYPE_SOUND
	_type_player.volume_db = -8.0
	add_child(_type_player)
	dialogue_label.spoke.connect(_on_spoke)
	# If the responses menu doesn't have a next action set, use this one
	if responses_menu.next_action.is_empty():
		responses_menu.next_action = next_action

	mutation_cooldown.timeout.connect(_on_mutation_cooldown_timeout)
	add_child(mutation_cooldown)

	if auto_start:
		if not is_instance_valid(dialogue_resource):
			assert(false, DMConstants.get_error_message(DMConstants.ERR_MISSING_RESOURCE_FOR_AUTOSTART))
		start()
	
func _on_spoke(letter: String, letter_index: int, _speed: float) -> void:
	if letter.strip_edges() == "" or letter_index % type_sound_every != 0:
		return   # sem som em espaços
	_type_player.pitch_scale = randf_range(0.9, 1.1)
	_type_player.play()

func _exit_tree() -> void:
	Input.mouse_mode = _prev_mouse_mode


# true se a linha atual tem alguma pista (url) que o jogador ainda NÃO coletou
func _line_has_pending_clue() -> bool:
	if not is_instance_valid(dialogue_line):
		return false
	for m in _clue_regex.search_all(dialogue_line.text):
		var id := m.get_string(1)
		if NotebookManager.CLUES.has(id) and not NotebookManager.has_clue(id):
			return true
	return false

func _prepare_responses(line: DialogueLine) -> void:
	for r in line.responses:
		var m := _lock_regex.search(r.text)
		if m:
			r.set_meta("unlock_id", m.get_string(1))
			r.text = r.text.substr(m.get_end())
		if r.has_meta("unlock_id"):
			r.is_allowed = DialogueUnlocks.is_unlocked(r.get_meta("unlock_id"))

func _on_clue_clicked(meta: Variant) -> void:
	get_viewport().set_input_as_handled()   # o clique não avança o diálogo
	var id := str(meta)
	if id.begins_with(UNLOCK_PREFIX):
		_on_unlock_clicked(id.trim_prefix(UNLOCK_PREFIX))
	else:
		NotebookManager.collect_clue(id)    
	balloon.grab_focus.call_deferred()      # garante que o teclado continue avançando

func _on_unlock_clicked(id: String) -> void:
	if not DialogueUnlocks.unlock(id):
		return   # já estava desbloqueado

	for r in dialogue_line.responses:
		if r.has_meta("unlock_id") and r.get_meta("unlock_id") == id:
			r.is_allowed = true
			_pending_unlock_texts.append(r.text)

	responses_menu.responses = dialogue_line.responses.duplicate()
	if responses_menu.visible:
		_play_unlock_animation()

func _play_unlock_animation() -> void:
	if _pending_unlock_texts.is_empty():
		return
	var texts := _pending_unlock_texts.duplicate()
	_pending_unlock_texts.clear()
	await get_tree().process_frame   # espera o menu montar os botões

	for item in responses_menu.get_menu_items():
		var btn := item as Button
		if btn == null or not (btn.text in texts):
			continue
		_type_button(btn, btn.text)


func _type_button(btn: Button, full_text: String) -> void:
	# amarelo em todos os estados do botão
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		btn.add_theme_color_override(c, UNLOCK_COLOR)

	# reserva a altura final para o botão não "pular" enquanto digita
	await get_tree().process_frame
	if not is_instance_valid(btn):
		return
	btn.custom_minimum_size.y = btn.size.y

	btn.text = ""
	for i in full_text.length():
		if not is_instance_valid(btn):
			return
		btn.text = full_text.substr(0, i + 1)
		await get_tree().create_timer(TYPE_SPEED).timeout

func _process(_delta: float) -> void:
	if is_instance_valid(dialogue_line):
		progress.visible = not dialogue_label.is_typing and dialogue_line.responses.size() == 0 and not dialogue_line.has_tag("voice")


func is_unlocked(id: String) -> bool:
	return DialogueUnlocks.is_unlocked(id)

func _unhandled_input(event: InputEvent) -> void:
	# Rede de segurança: se o foco estiver em outro controle, a tecla de avançar ainda funciona
	if is_waiting_for_input and is_instance_valid(dialogue_line) \
			and dialogue_line.responses.size() == 0 and event.is_action_pressed(next_action):
		get_viewport().set_input_as_handled()
		next(dialogue_line.next_id)
		return

	# Only the balloon is allowed to handle input while it's showing
	if will_block_other_input:
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	## Detect a change of locale and update the current dialogue line to show the new language
	if what == NOTIFICATION_TRANSLATION_CHANGED and _locale != TranslationServer.get_locale() and is_instance_valid(dialogue_label):
		_locale = TranslationServer.get_locale()
		var visible_ratio: float = dialogue_label.visible_ratio
		await dialogue_line.refresh()
		if visible_ratio < 1:
			dialogue_label.skip_typing()


## Start some dialogue
func start(with_dialogue_resource: DialogueResource = null, cue: String = "", extra_game_states: Array = []) -> void:
	_prev_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	temporary_game_states = [self] + extra_game_states
	is_waiting_for_input = false
	if is_instance_valid(with_dialogue_resource):
		dialogue_resource = with_dialogue_resource
	if not cue.is_empty():
		start_from_cue = cue
	dialogue_line = await dialogue_resource.get_next_dialogue_line(start_from_cue, temporary_game_states)
	show()

func _get_portrait(line: DialogueLine) -> Texture2D:
	var expr := line.get_tag_value("expr") if line.has_tag("expr") else ""
	# versão simples: usa a primeira tag como expressão
	var expression := line.tags[0] if line.tags.size() > 0 else "normal"
	var path := "res://portraits/%s_%s.png" % [line.character.to_lower(), expression]
	return load(path) if ResourceLoader.exists(path) else null

## Apply any changes to the balloon given a new [DialogueLine].
func apply_dialogue_line() -> void:
	mutation_cooldown.stop()

	progress.hide()
	is_waiting_for_input = false
	balloon.focus_mode = Control.FOCUS_ALL
	balloon.grab_focus()

	character_label.visible = not dialogue_line.character.is_empty()
	character_label.text = tr(dialogue_line.character, "dialogue")

	portrait.texture = portraits.get(dialogue_line.character, null)
	portrait.visible = portrait.texture != null

	dialogue_label.hide()
	dialogue_label.dialogue_line = dialogue_line

	responses_menu.hide()
	_prepare_responses(dialogue_line)
	responses_menu.responses = dialogue_line.responses

	# Show our balloon
	balloon.show()
	will_hide_balloon = false

	dialogue_label.show()
	if not dialogue_line.text.is_empty():
		dialogue_label.type_out()
		await dialogue_label.finished_typing

	# Wait for next line
	if dialogue_line.has_tag("voice"):
		audio_stream_player.stream = load(dialogue_line.get_tag_value("voice"))
		audio_stream_player.play()
		await audio_stream_player.finished
		next(dialogue_line.next_id)
	elif dialogue_line.responses.size() > 0:
		balloon.focus_mode = Control.FOCUS_NONE
		responses_menu.show()
		_play_unlock_animation()   # <-- nova linha (caso o clique tenha sido durante a digitação)
	elif dialogue_line.time != "":
		var time: float = dialogue_line.text.length() * 0.02 if dialogue_line.time == "auto" else dialogue_line.time.to_float()
		await get_tree().create_timer(time).timeout
		next(dialogue_line.next_id)
	else:
		is_waiting_for_input = true
		balloon.focus_mode = Control.FOCUS_ALL
		balloon.grab_focus()


## Go to the next line
func next(next_id: String) -> void:
	dialogue_line = await dialogue_resource.get_next_dialogue_line(next_id, temporary_game_states)


#region Signals


func _on_mutation_cooldown_timeout() -> void:
	if will_hide_balloon:
		will_hide_balloon = false
		balloon.hide()


func _on_mutated(mutation: Dictionary) -> void:
	if not mutation.is_inline:
		is_waiting_for_input = false
		will_hide_balloon = true
		mutation_cooldown.start(0.1)


func _on_balloon_gui_input(event: InputEvent) -> void:
	# Enquanto houver pista NÃO coletada na linha, o mouse só serve para clicar nela.
	# Depois de coletada, o mouse avança/pula a digitação normalmente.
	if event is InputEventMouseButton and _line_has_pending_clue():
		return

	# See if we need to skip typing of the dialogue
	if dialogue_label.is_typing:
		var mouse_was_clicked: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed()
		var skip_button_was_pressed: bool = event.is_action_pressed(skip_action)
		if mouse_was_clicked or skip_button_was_pressed:
			get_viewport().set_input_as_handled()
			dialogue_label.skip_typing()
			return

	if not is_waiting_for_input: return
	if dialogue_line.responses.size() > 0: return

	# When there are no response options the balloon itself is the clickable thing
	get_viewport().set_input_as_handled()

	if event is InputEventMouseButton and event.is_pressed() and event.button_index == MOUSE_BUTTON_LEFT:
		next(dialogue_line.next_id)
	elif event.is_action_pressed(next_action) and get_viewport().gui_get_focus_owner() == balloon:
		next(dialogue_line.next_id)


func _on_responses_menu_response_selected(response: DialogueResponse) -> void:
	next(response.next_id)


#endregion
