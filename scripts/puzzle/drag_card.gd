# DragCard.gd - carta arrastável (pista do bloco de notas ou item do inventário)
# Criada por código: DragCard.new() + setup(...)
extends PanelContainer
class_name DragCard

const IMAGE_SIZE := Vector2(200, 120)

var kind := "clue"   # "clue" ou "item"
var id := ""
var title := ""
var locked := false  # true = pista ainda não encontrada (não arrasta)

func setup(p_kind: String, p_id: String, p_title: String, p_text := "",
		p_texture: Texture2D = null, p_locked := false) -> void:
	kind = p_kind
	id = p_id
	title = p_title
	locked = p_locked
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN if locked else Control.CURSOR_DRAG

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)

	if p_texture:
		var tr := TextureRect.new()
		tr.texture = p_texture
		tr.custom_minimum_size = IMAGE_SIZE
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(tr)

	var t := Label.new()
	t.text = p_title
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(t)

	if p_text != "":
		var d := Label.new()
		d.text = p_text
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size.x = 200
		d.modulate = Color(1, 1, 1, 0.7)
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(d)

	if locked:
		modulate = Color(1, 1, 1, 0.55)

func _get_drag_data(_at_position: Vector2) -> Variant:
	if locked:
		return null
	var preview := PanelContainer.new()
	var l := Label.new()
	l.text = title
	preview.add_child(l)
	preview.modulate = Color(1, 1, 1, 0.85)
	set_drag_preview(preview)
	return {"kind": kind, "id": id, "title": title}
