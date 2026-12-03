extends CanvasLayer

const PSY_SHADER := preload("res://shaders/Psicodelico.gdshader")

var _black: ColorRect
var _psy: ColorRect
var _label: Label

func _ready() -> void:
	layer = 200
	process_mode = Node.PROCESS_MODE_ALWAYS
	_black = _make_rect(Color.BLACK)
	_psy = _make_rect(Color.WHITE)
	var mat := ShaderMaterial.new()
	mat.shader = PSY_SHADER
	_psy.material = mat

	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 28)
	_label.modulate.a = 0.0
	add_child(_label)

func _make_rect(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.modulate.a = 0.0
	add_child(r)
	return r


func fade_out(t := 0.8) -> void:
	var tw := create_tween()
	tw.tween_property(_black, "modulate:a", 1.0, t)
	await tw.finished

func fade_in(t := 0.8) -> void:
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_black, "modulate:a", 0.0, t)
	tw.tween_property(_psy, "modulate:a", 0.0, t)
	await tw.finished

func show_text(text: String, secs := 2.5) -> void:
	_label.text = text
	var tw := create_tween()
	tw.tween_property(_label, "modulate:a", 1.0, 0.5)
	tw.tween_interval(secs)
	tw.tween_property(_label, "modulate:a", 0.0, 0.5)
	await tw.finished

# Linhas psicodélicas: o zoom aumenta ("zum zum zum") e a pixelação diminui
func psychedelic(duration := 7.0) -> void:
	var mat := _psy.material as ShaderMaterial
	mat.set_shader_parameter("zoom", 2.0)
	mat.set_shader_parameter("pixelation", 8.0)
	Sfx.play("zumbido")
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_black, "modulate:a", 1.0, 0.5)
	tw.tween_property(_psy, "modulate:a", 1.0, 1.5)
	tw.tween_method(func(v): mat.set_shader_parameter("zoom", v), 2.0, 6.0, duration).set_ease(Tween.EASE_IN)
	tw.tween_method(func(v): mat.set_shader_parameter("pixelation", v), 8.0, 3.0, duration)
	await tw.finished

func change_scene(path: String, with_psychedelic := false) -> void:
	if with_psychedelic:
		await psychedelic()
	else:
		await fade_out()
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	await fade_in(1.0)
