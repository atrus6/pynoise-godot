extends Node
## Headless smoke test for the runtime noise graph editor (addons/
## godot_nodes/editor_ui/), mirroring test_all_nodes.gd's
## instantiate-and-print-get_code()-and-watch-stderr style. Doesn't touch
## GraphEdit/GraphNode at all -- NoiseGraphEditor._populate_graph() takes
## plain data specifically so this doesn't need a live windowing/viewport
## context, only PyNoiseNodeRegistry and a couple of node instances.

const PyNoiseNodeRegistry = preload("res://addons/godot_nodes/editor_ui/node_registry.gd")
const NoiseGraphEditor = preload("res://addons/godot_nodes/editor_ui/noise_graph_editor.gd")

const KNOWN_CATEGORIES := ["PyNoise", "PyNoise/Transform", "PyNoise/Combine"]

var _errors_seen := false

func _ready() -> void:
	_test_registry()
	_test_populate_graph()

	if _errors_seen:
		print("SMOKE TEST: FAILURES SEEN ABOVE")
	else:
		print("SMOKE TEST: graph editor registry + rebuild compiled cleanly")
	get_tree().quit()

func _fail(msg: String) -> void:
	_errors_seen = true
	push_error(msg)

func _test_registry() -> void:
	var entries := PyNoiseNodeRegistry.get_entries()
	if entries.size() != 31:
		_fail("expected 31 registry entries, got %d" % entries.size())
	for e: Dictionary in entries:
		if e.name == "" or not (e.category in KNOWN_CATEGORIES):
			_fail("bad registry entry: %s" % [e])

func _test_populate_graph() -> void:
	var editor := NoiseGraphEditor.new()

	var world_pos := preload("res://addons/godot_nodes/visual_shader/vsn_world_position.gd").new()
	var perlin := preload("res://addons/godot_nodes/visual_shader/vsn_perlin.gd").new()
	var scale_bias := preload("res://addons/godot_nodes/visual_shader/vsn_scale_bias.gd").new()

	# WorldPosition -> Perlin -> ScaleBias -> Output
	var nodes := [
		{"name": "wp", "vsnode": world_pos, "position": Vector2.ZERO, "is_output": false},
		{"name": "perlin", "vsnode": perlin, "position": Vector2.ZERO, "is_output": false},
		{"name": "sb", "vsnode": scale_bias, "position": Vector2.ZERO, "is_output": false},
		{"name": "out", "vsnode": null, "position": Vector2.ZERO, "is_output": true},
	]
	var connections := [
		{"from_node": "wp", "from_port": 0, "to_node": "perlin", "to_port": 0},
		{"from_node": "perlin", "from_port": 0, "to_node": "sb", "to_port": 0},
		{"from_node": "sb", "from_port": 0, "to_node": "out", "to_port": 0},
	]

	var preview_vs := VisualShader.new()
	preview_vs.set_mode(Shader.MODE_SPATIAL)
	var preview_final: int = editor._populate_graph(preview_vs, nodes, connections)
	if preview_final == -1:
		_fail("expected _populate_graph to find a node feeding Output")
	else:
		preview_vs.connect_nodes(VisualShader.TYPE_FRAGMENT, preview_final, 0, VisualShader.NODE_ID_OUTPUT, NoiseGraphEditor.OUTPUT_PORT_ALBEDO)
	print("-- preview graph --")
	print(preview_vs.get_code())

	var bake_vs := VisualShader.new()
	bake_vs.set_mode(Shader.MODE_SPATIAL)
	var bake_final: int = editor._populate_graph(bake_vs, nodes, connections)
	if bake_final != -1:
		editor._wire_bake_output(bake_vs, bake_final)
	else:
		_fail("expected bake graph to also find a node feeding Output")
	print("-- bake graph --")
	print(bake_vs.get_code())

	editor.free()
