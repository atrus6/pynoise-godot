class_name NoiseGraphEditor
extends Control
## Self-contained, reusable noise-graph-editing widget: an "Add Node" menu
## (addons/godot_nodes/editor_ui/node_registry.gd's entries, grouped by
## category) over a GraphEdit of NoiseGraphNode-wrapped
## VisualShaderNodeCustom instances (addons/godot_nodes/visual_shader/).
##
## Deliberately knows nothing about how the result is displayed -- no
## preview meshes, no PNG export -- it only manages the graph and, on every
## change, rebuilds a preview VisualShader plus one bake VisualShader per
## export shape, emitting them all via shader_rebuilt. The consumer (see
## demo/noise_graph_demo.gd) decides what to do with the resulting
## materials (apply to preview meshes, capture to PNG, ...).
##
## The preview and the bakes need different treatment: the preview reuses
## the existing "raw scalar straight into ALBEDO" convention already used
## throughout this addon's own smoke tests (see tests/test_all_nodes.gd),
## while each bake needs the noise's roughly [-1, 1] range remapped into
## [0, 1] *inside* the shader (via EMISSION, in a light-free capture
## viewport -- see noise_graph_demo.gd) since a plain LDR render clamps to
## [0, 1] before any post-capture remap could recover the sign.
##
## The sphere/cylinder bakes additionally need the noise sampled over that
## shape's actual curved surface, not a flat plane -- see
## BAKE_SHAPES_NEEDING_SURFACE_SUBSTITUTION and _populate_graph's
## substitute_position_source parameter. The mesh applied to those two
## bakes (see noise_graph_demo.gd) stashes each vertex's true surface
## position in the CUSTOM0 vertex channel; CUSTOM0 is a vertex-stage-only
## built-in, so getting it into the fragment stage (where noise generation
## happens, by this addon's convention) needs a VisualShader varying --
## see _add_surface_position_varying.

signal shader_rebuilt(preview_material: ShaderMaterial, bake_materials: Dictionary)


## bake_materials keys emitted by shader_rebuilt -- "square" samples the
## graph's own position sources unchanged (matches the flat preview plane);
## "sphere"/"cylinder" substitute a precomputed surface position (see
## _add_surface_position_varying) so the SAME noise recipe wraps seamlessly
## onto that shape's actual surface instead of a flat plane.
const BAKE_SHAPE_SQUARE := "square"
const BAKE_SHAPE_SPHERE := "sphere"
const BAKE_SHAPE_CYLINDER := "cylinder"
const BAKE_SHAPES_NEEDING_SURFACE_SUBSTITUTION := [BAKE_SHAPE_SPHERE, BAKE_SHAPE_CYLINDER]

const SURFACE_POSITION_VARYING := "bake_surface_position"

## Confirmed empirically (see CLAUDE.md) against Shader.MODE_SPATIAL's
## fragment Output node: input port 0 is ALBEDO, port 5 is EMISSION.
const OUTPUT_PORT_ALBEDO := 0
const OUTPUT_PORT_EMISSION := 5

const CATEGORY_ORDER := ["PyNoise", "PyNoise/Transform", "PyNoise/Combine"]

## Screen-pixel tolerance for right-click-to-disconnect -- see
## _on_graph_edit_gui_input. Generous on purpose: connection lines are thin
## (a couple pixels), so a tight tolerance makes the gesture feel broken
## even when it's working correctly.
const CONNECTION_DISCONNECT_PIXEL_THRESHOLD := 24.0

@onready var _graph_edit: GraphEdit = %GraphEdit
@onready var _add_button: MenuButton = %AddNodeButton

var _nodes_by_name: Dictionary = {}
var _counter := 0
var _dirty := false
var _menu_id_to_script: Dictionary = {}

const OUTPUT_MENU_SCRIPT := "__output__"

func _ready() -> void:
	_graph_edit.right_disconnects = true
	for a: int in NoiseGraphNode.VALUE_PORT_TYPES:
		for b: int in NoiseGraphNode.VALUE_PORT_TYPES:
			_graph_edit.add_valid_connection_type(a, b)
	_graph_edit.add_valid_connection_type(VisualShaderNode.PORT_TYPE_VECTOR_3D, VisualShaderNode.PORT_TYPE_VECTOR_3D)

	_graph_edit.connection_request.connect(_on_connection_request)
	_graph_edit.disconnection_request.connect(_on_disconnection_request)
	_graph_edit.delete_nodes_request.connect(_on_delete_nodes_request)
	_graph_edit.gui_input.connect(_on_graph_edit_gui_input)

	_build_add_menu()
	_add_output_node()

## right_disconnects (set above) lets you drag a wire off its input port to
## disconnect it, but that's not discoverable and doesn't work everywhere a
## user might click -- right-click directly on a connection line is the
## explicit, reliable way to cut it. get_closest_connection_at_point() wants
## raw local screen-space pixels (same space as event.position) -- NOT
## graph-space/position_offset units -- confirmed empirically; an earlier
## version of this code wrongly converted through scroll_offset/zoom, which
## happened to be a no-op at the default zoom (1.0) and scroll (0,0) used
## while first testing it, masking the bug until the view was actually
## panned or zoomed.
func _on_graph_edit_gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT):
		return
	var conn: Dictionary = _graph_edit.get_closest_connection_at_point(event.position, CONNECTION_DISCONNECT_PIXEL_THRESHOLD)
	if conn.is_empty():
		return
	_graph_edit.disconnect_node(conn.from_node, conn.from_port, conn.to_node, conn.to_port)
	_mark_dirty()
	_graph_edit.accept_event()

func _build_add_menu() -> void:
	var popup := _add_button.get_popup()
	popup.clear(true)
	_menu_id_to_script.clear()

	var by_category: Dictionary = {}
	for e: Dictionary in PyNoiseNodeRegistry.get_entries():
		var category: String = e.category
		if not by_category.has(category):
			by_category[category] = []
		(by_category[category] as Array).append(e)

	var next_id := 0
	for category in CATEGORY_ORDER:
		if not by_category.has(category):
			continue
		var submenu := PopupMenu.new()
		submenu.name = category.replace("/", "_") + "Menu"
		for e: Dictionary in by_category[category]:
			var id := next_id
			next_id += 1
			submenu.add_item(e.name, id)
			_menu_id_to_script[id] = e.script_path
		submenu.id_pressed.connect(_on_add_menu_id_pressed)
		popup.add_child(submenu)
		popup.add_submenu_node_item(category, submenu)

	var output_id := next_id
	popup.add_item("Output", output_id)
	_menu_id_to_script[output_id] = OUTPUT_MENU_SCRIPT
	popup.id_pressed.connect(_on_add_menu_id_pressed)

func _on_add_menu_id_pressed(id: int) -> void:
	if not _menu_id_to_script.has(id):
		return
	var script_path: String = _menu_id_to_script[id]
	if script_path == OUTPUT_MENU_SCRIPT:
		_add_output_node()
	else:
		var node := NoiseGraphNode.new()
		node.setup(script_path)
		_register_node(node)

#region Public API

## Adds a node from its VisualShader node script (see
## PyNoiseNodeRegistry.get_entries()) and returns its name for
## [method connect_ports]. [param at] is the position in graph space.
func add_noise_node(script_path: String, at: Vector2 = Vector2(-1, -1)) -> String:
	var node := NoiseGraphNode.new()
	node.setup(script_path)
	_register_node(node)
	if at.x >= 0.0:
		node.position_offset = at
	return node.name


## Adds the graph's output node and returns its name.
func add_output(at: Vector2 = Vector2(-1, -1)) -> String:
	_add_output_node()
	var node: NoiseGraphNode = _nodes_by_name["node_%d" % (_counter - 1)]
	if at.x >= 0.0:
		node.position_offset = at
	return node.name


## Connects an output port of one node to an input port of another.
func connect_ports(from_node: String, from_port: int, to_node: String, to_port: int) -> void:
	_on_connection_request(from_node, from_port, to_node, to_port)


## Removes every node, including the output.
func clear_graph() -> void:
	_graph_edit.clear_connections()
	for wrapper in _nodes_by_name.values():
		wrapper.queue_free()
	_nodes_by_name.clear()
	_mark_dirty()

#endregion


func _add_output_node() -> void:
	var node := NoiseGraphNode.new()
	node.setup_as_output()
	_register_node(node)

func _register_node(node: NoiseGraphNode) -> void:
	node.name = "node_%d" % _counter
	node.position_offset = Vector2(80, 80) + Vector2((_counter * 220) % 700, (_counter * 140) % 500)
	_counter += 1
	node.graph_dirty.connect(_mark_dirty)
	_graph_edit.add_child(node)
	_nodes_by_name[node.name] = node
	_mark_dirty()

func _port_family(port_type: int) -> int:
	return 0 if port_type in NoiseGraphNode.VALUE_PORT_TYPES else 1

func _on_connection_request(from_node: StringName, from_port: int, to_node: StringName, to_port: int) -> void:
	var from_wrapper: NoiseGraphNode = _nodes_by_name.get(String(from_node))
	var to_wrapper: NoiseGraphNode = _nodes_by_name.get(String(to_node))
	if from_wrapper == null or to_wrapper == null or from_wrapper.vsnode == null:
		return

	var from_type := from_wrapper.vsnode._get_output_port_type(from_port)
	var to_type: int = VisualShaderNode.PORT_TYPE_SCALAR if to_wrapper.is_output else to_wrapper.vsnode._get_input_port_type(to_port)

	if _port_family(from_type) != _port_family(to_type):
		push_warning("PyNoise graph editor: rejected connection between incompatible port types")
		return

	_graph_edit.connect_node(from_node, from_port, to_node, to_port)
	_mark_dirty()

func _on_disconnection_request(from_node: StringName, from_port: int, to_node: StringName, to_port: int) -> void:
	_graph_edit.disconnect_node(from_node, from_port, to_node, to_port)
	_mark_dirty()

func _on_delete_nodes_request(nodes: Array[StringName]) -> void:
	for n in nodes:
		var wrapper: NoiseGraphNode = _nodes_by_name.get(String(n))
		if wrapper == null:
			continue
		_nodes_by_name.erase(String(n))
		wrapper.queue_free()
	_mark_dirty()

func _mark_dirty() -> void:
	if _dirty:
		return
	_dirty = true
	call_deferred("_rebuild_if_dirty")

func _rebuild_if_dirty() -> void:
	if not _dirty:
		return
	_dirty = false
	_rebuild()

## A "position source" is a node that originates a position (output port
## type VECTOR_3D) without transforming an existing one (no VECTOR_3D
## input) -- e.g. PyNoiseWorldPosition (0 inputs) or PyNoiseSeededPosition
## (1 scalar seed input, but nothing VECTOR_3D). This deliberately excludes
## position-TRANSFORM nodes like ScalePoint/RotatePoint/Displace, which do
## have a VECTOR_3D input. Used by _populate_graph to find what to swap out
## for a surface-position substitute when baking a curved-surface export.
func _is_position_source(vsnode: VisualShaderNodeCustom) -> bool:
	if vsnode == null:
		return false
	if vsnode._get_output_port_count() != 1 or vsnode._get_output_port_type(0) != VisualShaderNode.PORT_TYPE_VECTOR_3D:
		return false
	for i in vsnode._get_input_port_count():
		if vsnode._get_input_port_type(i) == VisualShaderNode.PORT_TYPE_VECTOR_3D:
			return false
	return true

## Builds `vs`'s non-output nodes/connections from plain data (rather than
## live GraphNodes) so this is exercisable headlessly, with no GraphEdit/
## viewport needed -- see tests/test_graph_editor.gd. `nodes` is an Array of
## {name, vsnode, position, is_output} and `connections` is shaped like
## GraphEdit.get_connection_list() ({from_node, from_port, to_node,
## to_port}). Returns the VisualShader node id feeding the Output
## pseudo-node's single input, or -1 if nothing does.
##
## When `substitute_position_source` is true, every position-source node
## (see _is_position_source) is replaced with a VisualShaderNodeVaryingGetter
## reading SURFACE_POSITION_VARYING -- same graph topology, different origin
## for the position data -- for sampling the noise over a precomputed
## curved-surface mesh instead of the interactive preview's live
## vertex/world position. Callers must have already wired that varying via
## _add_surface_position_varying(vs) before calling this with true.
func _populate_graph(vs: VisualShader, nodes: Array, connections: Array, substitute_position_source: bool = false) -> int:
	var id_map: Dictionary = {}
	var output_name := ""
	for n: Dictionary in nodes:
		if n.is_output:
			output_name = n.name
			continue
		var node_to_add: VisualShaderNode = n.vsnode
		if substitute_position_source and _is_position_source(n.vsnode):
			var getter := VisualShaderNodeVaryingGetter.new()
			getter.varying_name = SURFACE_POSITION_VARYING
			getter.varying_type = VisualShader.VARYING_TYPE_VECTOR_3D
			node_to_add = getter
		var id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
		vs.add_node(VisualShader.TYPE_FRAGMENT, node_to_add, n.get("position", Vector2.ZERO), id)
		id_map[n.name] = id

	var final_id := -1
	for c: Dictionary in connections:
		var from_name := String(c.from_node)
		var to_name := String(c.to_node)
		if to_name == output_name and int(c.to_port) == 0:
			if id_map.has(from_name):
				final_id = id_map[from_name]
			continue
		if not id_map.has(from_name) or not id_map.has(to_name):
			continue
		var err := vs.connect_nodes(VisualShader.TYPE_FRAGMENT, id_map[from_name], int(c.from_port), id_map[to_name], int(c.to_port))
		if err != OK:
			push_warning("PyNoise graph editor: failed to connect %s:%d -> %s:%d (%s)" % [from_name, c.from_port, to_name, c.to_port, error_string(err)])

	return final_id

## Remaps `final_id`'s raw ~[-1, 1] output to [0, 1] in-shader (value * 0.5
## + 0.5) before wiring it into EMISSION -- see class doc comment for why
## this can't be done as a post-capture step on the exported PNG.
func _wire_bake_output(vs: VisualShader, final_id: int) -> void:
	var half_a := VisualShaderNodeFloatConstant.new()
	half_a.constant = 0.5
	var half_a_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, half_a, Vector2.ZERO, half_a_id)

	var mul := VisualShaderNodeFloatOp.new()
	mul.operator = VisualShaderNodeFloatOp.OP_MUL
	var mul_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, mul, Vector2.ZERO, mul_id)

	var half_b := VisualShaderNodeFloatConstant.new()
	half_b.constant = 0.5
	var half_b_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, half_b, Vector2.ZERO, half_b_id)

	var add := VisualShaderNodeFloatOp.new()
	add.operator = VisualShaderNodeFloatOp.OP_ADD
	var add_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, add, Vector2.ZERO, add_id)

	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, final_id, 0, mul_id, 0)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, half_a_id, 0, mul_id, 1)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, mul_id, 0, add_id, 0)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, half_b_id, 0, add_id, 1)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, add_id, 0, VisualShader.NODE_ID_OUTPUT, OUTPUT_PORT_EMISSION)

func _current_graph_data() -> Dictionary:
	var nodes: Array = []
	for node_name: String in _nodes_by_name:
		var wrapper: NoiseGraphNode = _nodes_by_name[node_name]
		nodes.append({
			"name": node_name,
			"vsnode": wrapper.vsnode,
			"position": wrapper.position_offset,
			"is_output": wrapper.is_output,
		})
	return {"nodes": nodes, "connections": _graph_edit.get_connection_list()}

## CUSTOM0 (the mesh channel carrying the precomputed surface position --
## see noise_graph_demo.gd) is a vertex-stage-only built-in in Godot's
## spatial shading language; getting it into the fragment stage (where
## noise generation happens) needs an explicit VisualShader varying:
## declare it, then read CUSTOM0 in the vertex stage and write it into the
## varying there, so _populate_graph's VaryingGetter substitutes can read
## it back in the fragment stage.
func _add_surface_position_varying(vs: VisualShader) -> void:
	vs.add_varying(SURFACE_POSITION_VARYING, VisualShader.VARYING_MODE_VERTEX_TO_FRAG_LIGHT, VisualShader.VARYING_TYPE_VECTOR_3D)

	var custom0_input := VisualShaderNodeInput.new()
	custom0_input.set_input_name("custom0")
	var input_id := vs.get_valid_node_id(VisualShader.TYPE_VERTEX)
	vs.add_node(VisualShader.TYPE_VERTEX, custom0_input, Vector2.ZERO, input_id)

	var setter := VisualShaderNodeVaryingSetter.new()
	setter.varying_name = SURFACE_POSITION_VARYING
	setter.varying_type = VisualShader.VARYING_TYPE_VECTOR_3D
	var setter_id := vs.get_valid_node_id(VisualShader.TYPE_VERTEX)
	vs.add_node(VisualShader.TYPE_VERTEX, setter, Vector2.ZERO, setter_id)

	vs.connect_nodes(VisualShader.TYPE_VERTEX, input_id, 0, setter_id, 0)

func _build_bake_material(nodes: Array, connections: Array, shape: String) -> ShaderMaterial:
	var vs := VisualShader.new()
	vs.set_mode(Shader.MODE_SPATIAL)
	var substitute: bool = shape in BAKE_SHAPES_NEEDING_SURFACE_SUBSTITUTION
	if substitute:
		_add_surface_position_varying(vs)
	var final_id := _populate_graph(vs, nodes, connections, substitute)
	if final_id != -1:
		_wire_bake_output(vs, final_id)
	@warning_ignore("shadowed_variable_base_class")
	var material := ShaderMaterial.new()
	material.shader = vs
	return material

func _rebuild() -> void:
	var data := _current_graph_data()
	var nodes: Array = data.nodes
	var connections: Array = data.connections

	var preview_vs := VisualShader.new()
	preview_vs.set_mode(Shader.MODE_SPATIAL)
	var preview_final := _populate_graph(preview_vs, nodes, connections)
	if preview_final != -1:
		preview_vs.connect_nodes(VisualShader.TYPE_FRAGMENT, preview_final, 0, VisualShader.NODE_ID_OUTPUT, OUTPUT_PORT_ALBEDO)
	var preview_material := ShaderMaterial.new()
	preview_material.shader = preview_vs

	var bake_materials: Dictionary = {
		BAKE_SHAPE_SQUARE: _build_bake_material(nodes, connections, BAKE_SHAPE_SQUARE),
		BAKE_SHAPE_SPHERE: _build_bake_material(nodes, connections, BAKE_SHAPE_SPHERE),
		BAKE_SHAPE_CYLINDER: _build_bake_material(nodes, connections, BAKE_SHAPE_CYLINDER),
	}

	shader_rebuilt.emit(preview_material, bake_materials)
