class_name MapAidsRow
extends BoxContainer
## The map mode and scale beside the minimap, at the bottom right of the map;
## above it when the space between the side panels is too narrow for both
## (long words in some languages, a wide event list).

## Holds the map mode picker and the scale bar.
var modes := VBoxContainer.new()
## Holds the minimap and the zoom slider.
var maps := HBoxContainer.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modes.alignment = BoxContainer.ALIGNMENT_END
	maps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	maps.size_flags_horizontal = Control.SIZE_SHRINK_END
	add_child(modes)
	add_child(maps)
	for part: Control in [modes, maps]:
		part.minimum_size_changed.connect(_fit)


func _ready() -> void:
	(get_parent() as Control).resized.connect(_fit)
	_fit()


func _fit() -> void:
	if not is_inside_tree():
		return
	var needed := modes.get_combined_minimum_size().x + maps.get_combined_minimum_size().x
	needed += get_theme_constant("separation")
	vertical = needed > (get_parent() as Control).size.x
	modes.size_flags_horizontal = SIZE_SHRINK_END if vertical else SIZE_FILL
