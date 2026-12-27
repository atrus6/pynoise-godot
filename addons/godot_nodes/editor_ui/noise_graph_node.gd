class_name NoiseGraphNode
extends GraphNode
## A single node in the runtime noise graph editor (addons/godot_nodes/
## editor_ui/noise_graph_editor.gd). Wraps one VisualShaderNodeCustom
## instance (see visual_shader/) and builds its rows -- ports plus, for the
## handful of node types that use @export properties instead of ports
## (Const.value, Curve's/Terrace's point arrays, Perlin/Billow/RidgedMulti's
## quality), inline property editors -- purely by reflecting on the wrapped
## instance. There's no per-node-type UI code here; every node type in
## visual_shader/ is handled generically through the same _get_input_port_*/
## _get_output_port_*/get_property_list() calls every node file already
## implements for the VisualShader editor's benefit.
##
## Also doubles as the graph's single "Output" pseudo-node when `is_output`
## is true (vsnode stays null): a single scalar input with no
## VisualShaderNodeCustom behind it, marking where the composed value flows
## out to (see noise_graph_editor.gd's _populate_graph).

signal graph_dirty

var vsnode: VisualShaderNodeCustom = null
var is_output := false

const PORT_COLORS := {
	VisualShaderNode.PORT_TYPE_SCALAR: Color(0.42, 0.65, 0.95),
	VisualShaderNode.PORT_TYPE_SCALAR_INT: Color(0.35, 0.8, 0.7),
	VisualShaderNode.PORT_TYPE_BOOLEAN: Color(0.9, 0.45, 0.6),
	VisualShaderNode.PORT_TYPE_VECTOR_3D: Color(0.95, 0.7, 0.3),
}

## SCALAR/SCALAR_INT/BOOLEAN are mutually wireable ("value" family);
## VECTOR_3D ("position" family) is its own. Used by noise_graph_editor.gd
## to reject nonsensical drags (e.g. a position into a value input).
const VALUE_PORT_TYPES := [
	VisualShaderNode.PORT_TYPE_SCALAR,
	VisualShaderNode.PORT_TYPE_SCALAR_INT,
	VisualShaderNode.PORT_TYPE_BOOLEAN,
]

func setup(script_path: String) -> void:
	var script: GDScript = load(script_path)
	vsnode = script.new()
	title = _short_title(vsnode._get_name())
	_build_rows()

func setup_as_output() -> void:
	is_output = true
	title = "Output"
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = "value"
	row.add_child(label)
	add_child(row)
	set_slot(0, true, VisualShaderNode.PORT_TYPE_SCALAR, PORT_COLORS[VisualShaderNode.PORT_TYPE_SCALAR], false, 0, Color())

func _short_title(node_name: String) -> String:
	if node_name.begins_with("PyNoise"):
		return node_name.substr("PyNoise".length())
	return node_name

func _build_rows() -> void:
	var slot_index := 0

	var out_count := vsnode._get_output_port_count()
	for i in out_count:
		var row := HBoxContainer.new()
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spacer)
		var label := Label.new()
		label.text = vsnode._get_output_port_name(i)
		row.add_child(label)
		add_child(row)
		var ptype := vsnode._get_output_port_type(i)
		set_slot(slot_index, false, 0, Color(), true, ptype, PORT_COLORS.get(ptype, Color.WHITE))
		slot_index += 1

	var in_count := vsnode._get_input_port_count()
	for i in in_count:
		var row := HBoxContainer.new()
		var label := Label.new()
		label.text = vsnode._get_input_port_name(i)
		row.add_child(label)
		var ptype := vsnode._get_input_port_type(i)
		var editor := _make_inline_editor(i, ptype)
		if editor:
			var spacer := Control.new()
			spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(spacer)
			row.add_child(editor)
		add_child(row)
		set_slot(slot_index, true, ptype, PORT_COLORS.get(ptype, Color.WHITE), false, 0, Color())
		slot_index += 1

	_build_export_section()

## Not every node type calls set_input_port_default_value() for every port
## in _init() (e.g. Curve/Abs/Add-style nodes that always expect the port
## wired) -- get_input_port_default_value() returns null (TYPE_NIL) for
## those, so callers must fall back rather than blindly coercing.
func _port_default(port: int, fallback: Variant) -> Variant:
	var v: Variant = vsnode.get_input_port_default_value(port)
	if v == null:
		return fallback
	return v

func _make_inline_editor(port: int, port_type: int) -> Control:
	match port_type:
		VisualShaderNode.PORT_TYPE_SCALAR:
			var spin := SpinBox.new()
			spin.step = 0.01
			spin.min_value = -1000000.0
			spin.max_value = 1000000.0
			spin.allow_greater = true
			spin.allow_lesser = true
			spin.custom_minimum_size = Vector2(80, 0)
			spin.value = float(_port_default(port, 0.0))
			spin.value_changed.connect(func(v: float) -> void:
				vsnode.set_input_port_default_value(port, v)
				graph_dirty.emit()
			)
			return spin
		VisualShaderNode.PORT_TYPE_SCALAR_INT:
			var spin := SpinBox.new()
			spin.step = 1
			spin.rounded = true
			spin.min_value = -1000000
			spin.max_value = 1000000
			spin.allow_greater = true
			spin.allow_lesser = true
			spin.custom_minimum_size = Vector2(70, 0)
			spin.value = float(_port_default(port, 0))
			spin.value_changed.connect(func(v: float) -> void:
				vsnode.set_input_port_default_value(port, int(v))
				graph_dirty.emit()
			)
			return spin
		VisualShaderNode.PORT_TYPE_BOOLEAN:
			var check := CheckBox.new()
			check.button_pressed = bool(_port_default(port, false))
			check.toggled.connect(func(pressed: bool) -> void:
				vsnode.set_input_port_default_value(port, pressed)
				graph_dirty.emit()
			)
			return check
	# PORT_TYPE_VECTOR_3D and anything else: no inline editor, always wired.
	return null

## Second, generic section for the handful of node types that carry real
## @export properties instead of ports (see class doc comment). Reads
## PROPERTY_USAGE_SCRIPT_VARIABLE off get_property_list() to isolate the
## node's own exports from inherited Resource/VisualShaderNode properties.
func _build_export_section() -> void:
	var script_props: Array[Dictionary] = []
	for p: Dictionary in vsnode.get_property_list():
		if int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			script_props.append(p)
	if script_props.is_empty():
		return

	add_child(HSeparator.new())
	for p in script_props:
		_build_property_row(p)

func _build_property_row(p: Dictionary) -> void:
	var prop_name: String = p.name
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = prop_name
	row.add_child(label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	match int(p.type):
		TYPE_FLOAT:
			var spin := SpinBox.new()
			spin.step = 0.01
			spin.min_value = -1000000.0
			spin.max_value = 1000000.0
			spin.allow_greater = true
			spin.allow_lesser = true
			spin.custom_minimum_size = Vector2(80, 0)
			spin.value = float(vsnode.get(prop_name))
			spin.value_changed.connect(func(v: float) -> void:
				vsnode.set(prop_name, v)
				graph_dirty.emit()
			)
			row.add_child(spin)
		TYPE_INT:
			if int(p.hint) == PROPERTY_HINT_ENUM:
				row.add_child(_build_enum_option(prop_name, String(p.hint_string)))
			else:
				var spin := SpinBox.new()
				spin.step = 1
				spin.rounded = true
				spin.min_value = -1000000
				spin.max_value = 1000000
				spin.allow_greater = true
				spin.allow_lesser = true
				spin.value = float(vsnode.get(prop_name))
				spin.value_changed.connect(func(v: float) -> void:
					vsnode.set(prop_name, int(v))
					graph_dirty.emit()
				)
				row.add_child(spin)
		TYPE_PACKED_FLOAT32_ARRAY:
			row.add_child(_build_float_array_edit(prop_name))

	add_child(row)

func _build_enum_option(prop_name: String, hint_string: String) -> OptionButton:
	var option := OptionButton.new()
	var choices: Array[Dictionary] = []
	for chunk: String in hint_string.split(","):
		var parts := chunk.split(":")
		if parts.size() != 2:
			continue
		choices.append({"label": parts[0], "value": int(parts[1])})
	for c in choices:
		option.add_item(c.label)
	var current: int = int(vsnode.get(prop_name))
	for idx in choices.size():
		if int(choices[idx].value) == current:
			option.select(idx)
			break
	option.item_selected.connect(func(idx: int) -> void:
		vsnode.set(prop_name, choices[idx].value)
		graph_dirty.emit()
	)
	return option

func _build_float_array_edit(prop_name: String) -> LineEdit:
	var line := LineEdit.new()
	line.custom_minimum_size = Vector2(140, 0)
	var arr: PackedFloat32Array = vsnode.get(prop_name)
	var strs: Array[String] = []
	for v: float in arr:
		strs.append(str(v))
	line.text = ", ".join(strs)
	line.text_submitted.connect(func(text: String) -> void:
		var values := PackedFloat32Array()
		for chunk: String in text.split(","):
			var s := chunk.strip_edges()
			if s != "":
				values.append(s.to_float())
		vsnode.set(prop_name, values)
		graph_dirty.emit()
	)
	return line
