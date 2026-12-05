# ItemToast.gd (AUTOLOAD) - aviso "Item obtido" no rodapé da tela.
# O autoload PRECISA se chamar exatamente ItemToast e ficar DEPOIS do InventoryManager.
extends CanvasLayer

const DISPLAY_TIME := 2.5
const FADE_TIME := 0.35

var _panel: PanelContainer
var _label: Label
var _queue: Array[String] = []
var _showing := false

func _ready() -> void:
	layer = 127
	process_mode = Node.PROCESS_MODE_ALWAYS   # funciona com o inventário/puzzle pausando o jogo

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_bottom", 48)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_END
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(vbox)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(hbox)

	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.modulate.a = 0.0
	hbox.add_child(_panel)

	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 22)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_label)

	InventoryManager.item_added.connect(_on_item_added)

func _on_item_added(item: ItemResource) -> void:
	Sfx.play("item")
	show_message("Item obtido: " + item.name)

# Pode ser usado para qualquer aviso: ItemToast.show_message("texto")
func show_message(text: String) -> void:
	_queue.append(text)
	if not _showing:
		_show_next()

func _show_next() -> void:
	if _queue.is_empty():
		_showing = false
		return
	_showing = true
	_label.text = _queue.pop_front()
	var tw := create_tween()
	tw.tween_property(_panel, "modulate:a", 1.0, FADE_TIME)
	tw.tween_interval(DISPLAY_TIME)
	tw.tween_property(_panel, "modulate:a", 0.0, FADE_TIME)
	tw.finished.connect(_show_next)
