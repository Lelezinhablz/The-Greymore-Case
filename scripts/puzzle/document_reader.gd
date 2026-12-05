# Uso: DocumentReader.show_document(get_tree(), "Título", "texto [url=id]pista[/url]")
extends CanvasLayer
class_name DocumentReader

static var is_open := false
static var _closed_frame := -10

var title_text := ""
var body_text := ""
var _prev_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE

# true enquanto aberto e por 1 frame depois (evita o mesmo Enter reabrir)
static func blocking() -> bool:
	return is_open or Engine.get_process_frames() - _closed_frame <= 1

static func show_document(tree: SceneTree, title: String, text: String) -> void:
	if is_open:
		return
	var reader := DocumentReader.new()
	reader.title_text = title
	reader.body_text = text
	tree.root.add_child(reader)

func _ready() -> void:
	layer = 120                       # abaixo dos toasts (127/128)
	process_mode = Node.PROCESS_MODE_ALWAYS
	is_open = true
	_prev_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.8)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(680, 460)
	center.add_child(panel)

	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)

	var title := Label.new()
	title.text = title_text
	title.add_theme_font_size_override("font_size", 26)
	box.add_child(title)

	var body := RichTextLabel.new()
	body.bbcode_enabled = true
	body.text = body_text
	body.meta_underlined = true
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.focus_mode = Control.FOCUS_NONE
	body.meta_clicked.connect(_on_meta_clicked)
	box.add_child(body)

	var hint := Label.new()
	hint.text = "Clique nas pistas destacadas  |  [Enter] Fechar"
	hint.modulate = Color(1, 1, 1, 0.6)
	box.add_child(hint)

	var close_btn := Button.new()
	close_btn.text = "Fechar"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(close)
	box.add_child(close_btn)

func _on_meta_clicked(meta: Variant) -> void:
	NotebookManager.collect_clue(str(meta))   # o ClueToast avisa "Pista coletada"

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") and not event.is_echo():
		get_viewport().set_input_as_handled()
		close()

func close() -> void:
	is_open = false
	_closed_frame = Engine.get_process_frames()
	Input.mouse_mode = _prev_mouse_mode
	queue_free()

func _exit_tree() -> void:
	is_open = false
