class_name RotateNotice
extends ColorRect
## Browsers (iPhone above all) cannot be forced into landscape, so ask for it.

signal entered


func _ready() -> void:
	color = Style.INK
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var l := Style.text("RUOTA IL TELEFONO", 84, Style.CREAM, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_viewport().size_changed.connect(_check)
	_check.call_deferred()


func _check() -> void:
	var view := get_viewport().get_visible_rect().size
	var portrait := Platform.is_mobile and view.y > view.x
	if portrait and not visible:
		entered.emit()
	if portrait:
		size = view
		get_child(0).size = view
	visible = portrait
