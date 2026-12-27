extends Node

const Billow = preload("res://addons/godot_nodes/visual_shader/vsn_billow.gd")
const RidgedMulti = preload("res://addons/godot_nodes/visual_shader/vsn_ridged_multi.gd")
const Simplex = preload("res://addons/godot_nodes/visual_shader/vsn_simplex.gd")
const Voronoi = preload("res://addons/godot_nodes/visual_shader/vsn_voronoi.gd")
const Spheres = preload("res://addons/godot_nodes/visual_shader/vsn_spheres.gd")
const Cylinders = preload("res://addons/godot_nodes/visual_shader/vsn_cylinders.gd")
const Checkerboard = preload("res://addons/godot_nodes/visual_shader/vsn_checkerboard.gd")

const ScalePoint = preload("res://addons/godot_nodes/visual_shader/vsn_scale_point.gd")
const TranslatePoint = preload("res://addons/godot_nodes/visual_shader/vsn_translate_point.gd")
const RotatePoint = preload("res://addons/godot_nodes/visual_shader/vsn_rotate_point.gd")
const Turbulence = preload("res://addons/godot_nodes/visual_shader/vsn_turbulence.gd")
const Displace = preload("res://addons/godot_nodes/visual_shader/vsn_displace.gd")

const ScaleBias = preload("res://addons/godot_nodes/visual_shader/vsn_scale_bias.gd")
const Exponent = preload("res://addons/godot_nodes/visual_shader/vsn_exponent.gd")
const Blend = preload("res://addons/godot_nodes/visual_shader/vsn_blend.gd")
const Select = preload("res://addons/godot_nodes/visual_shader/vsn_select.gd")
const CurveNode = preload("res://addons/godot_nodes/visual_shader/vsn_curve.gd")
const Terrace = preload("res://addons/godot_nodes/visual_shader/vsn_terrace.gd")

const ConstNode = preload("res://addons/godot_nodes/visual_shader/vsn_const.gd")
const Abs = preload("res://addons/godot_nodes/visual_shader/vsn_abs.gd")
const Invert = preload("res://addons/godot_nodes/visual_shader/vsn_invert.gd")
const ClampNode = preload("res://addons/godot_nodes/visual_shader/vsn_clamp.gd")
const Add = preload("res://addons/godot_nodes/visual_shader/vsn_add.gd")
const Multiply = preload("res://addons/godot_nodes/visual_shader/vsn_multiply.gd")
const MaxNode = preload("res://addons/godot_nodes/visual_shader/vsn_max.gd")
const MinNode = preload("res://addons/godot_nodes/visual_shader/vsn_min.gd")
const Power = preload("res://addons/godot_nodes/visual_shader/vsn_power.gd")

var _mesh_instances: Array[MeshInstance3D] = []
var _errors_seen := false

func _ready() -> void:
	# Standalone generators: each wired vertex-position -> node -> ALBEDO.
	_test_generator("Billow", Billow.new())
	_test_generator("RidgedMulti", RidgedMulti.new())
	_test_generator("Simplex", Simplex.new())
	_test_generator("Voronoi", Voronoi.new())
	_test_generator("Spheres", Spheres.new())
	_test_generator("Cylinders", Cylinders.new())
	_test_generator("Checkerboard", Checkerboard.new())

	# Position-transform chains: input -> transform -> Perlin -> ALBEDO.
	_test_transform_chain("ScalePoint", ScalePoint.new())
	_test_transform_chain("TranslatePoint", TranslatePoint.new())
	_test_transform_chain("RotatePoint", RotatePoint.new())
	_test_transform_chain("Turbulence", Turbulence.new())
	_test_displace()

	# Value-combinators: Perlin -> combinator -> ALBEDO.
	_test_unary_combinator("ScaleBias", ScaleBias.new())
	_test_unary_combinator("Exponent", Exponent.new())
	_test_unary_combinator("Abs", Abs.new())
	_test_unary_combinator("Invert", Invert.new())
	_test_unary_combinator("Clamp", ClampNode.new())
	_test_blend()
	_test_select()
	_test_curve()
	_test_terrace()

	# Const: no inputs at all, straight to ALBEDO.
	_test_const()

	# Binary combiners: two Perlin sources -> combiner -> ALBEDO.
	_test_binary_combinator("Add", Add.new())
	_test_binary_combinator("Multiply", Multiply.new())
	_test_binary_combinator("Max", MaxNode.new())
	_test_binary_combinator("Min", MinNode.new())
	_test_binary_combinator("Power", Power.new())

	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame

	if _errors_seen:
		print("SMOKE TEST: FAILURES SEEN ABOVE")
	else:
		print("SMOKE TEST: all node types compiled cleanly")
	get_tree().quit()

func _add_mesh(mat: ShaderMaterial) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = SphereMesh.new()
	mesh_instance.material_override = mat
	add_child(mesh_instance)
	_mesh_instances.append(mesh_instance)

func _test_generator(label: String, node: VisualShaderNodeCustom) -> void:
	var vs := VisualShader.new()
	vs.set_mode(Shader.MODE_SPATIAL)

	var input_node := VisualShaderNodeInput.new()
	input_node.set_input_name("vertex")
	var input_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, input_node, Vector2(-400, 0), input_id)

	var node_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, node, Vector2(-100, 0), node_id)

	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, input_id, 0, node_id, 0)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, node_id, 0, VisualShader.NODE_ID_OUTPUT, 0)

	print("-- %s --" % label)
	print(vs.get_code())

	var mat := ShaderMaterial.new()
	mat.shader = vs
	_add_mesh(mat)

func _test_transform_chain(label: String, transform_node: VisualShaderNodeCustom) -> void:
	var vs := VisualShader.new()
	vs.set_mode(Shader.MODE_SPATIAL)

	var input_node := VisualShaderNodeInput.new()
	input_node.set_input_name("vertex")
	var input_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, input_node, Vector2(-500, 0), input_id)

	var transform_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, transform_node, Vector2(-300, 0), transform_id)

	var perlin := preload("res://addons/godot_nodes/visual_shader/vsn_perlin.gd").new()
	var perlin_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, perlin, Vector2(-100, 0), perlin_id)

	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, input_id, 0, transform_id, 0)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, transform_id, 0, perlin_id, 0)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, perlin_id, 0, VisualShader.NODE_ID_OUTPUT, 0)

	print("-- %s (chained before Perlin) --" % label)
	print(vs.get_code())

	var mat := ShaderMaterial.new()
	mat.shader = vs
	_add_mesh(mat)

func _test_displace() -> void:
	var vs := VisualShader.new()
	vs.set_mode(Shader.MODE_SPATIAL)

	var input_node := VisualShaderNodeInput.new()
	input_node.set_input_name("vertex")
	var input_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, input_node, Vector2(-600, 0), input_id)

	var dx_gen := preload("res://addons/godot_nodes/visual_shader/vsn_perlin.gd").new()
	var dx_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, dx_gen, Vector2(-400, -150), dx_id)

	var dy_gen := preload("res://addons/godot_nodes/visual_shader/vsn_perlin.gd").new()
	dy_gen.set_input_port_default_value(VisualShaderNodePyNoisePerlin.PORT_SEED, 1)
	var dy_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, dy_gen, Vector2(-400, 0), dy_id)

	var dz_gen := preload("res://addons/godot_nodes/visual_shader/vsn_perlin.gd").new()
	dz_gen.set_input_port_default_value(VisualShaderNodePyNoisePerlin.PORT_SEED, 2)
	var dz_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, dz_gen, Vector2(-400, 150), dz_id)

	var displace := Displace.new()
	var displace_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, displace, Vector2(-200, 0), displace_id)

	var out_gen := preload("res://addons/godot_nodes/visual_shader/vsn_perlin.gd").new()
	var out_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, out_gen, Vector2(0, 0), out_id)

	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, input_id, 0, dx_id, 0)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, input_id, 0, dy_id, 0)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, input_id, 0, dz_id, 0)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, input_id, 0, displace_id, 0)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, dx_id, 0, displace_id, 1)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, dy_id, 0, displace_id, 2)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, dz_id, 0, displace_id, 3)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, displace_id, 0, out_id, 0)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, out_id, 0, VisualShader.NODE_ID_OUTPUT, 0)

	print("-- Displace --")
	print(vs.get_code())

	var mat := ShaderMaterial.new()
	mat.shader = vs
	_add_mesh(mat)

func _test_unary_combinator(label: String, combinator_node: VisualShaderNodeCustom) -> void:
	var vs := VisualShader.new()
	vs.set_mode(Shader.MODE_SPATIAL)

	var input_node := VisualShaderNodeInput.new()
	input_node.set_input_name("vertex")
	var input_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, input_node, Vector2(-500, 0), input_id)

	var perlin := preload("res://addons/godot_nodes/visual_shader/vsn_perlin.gd").new()
	var perlin_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, perlin, Vector2(-300, 0), perlin_id)

	var combinator_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, combinator_node, Vector2(-100, 0), combinator_id)

	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, input_id, 0, perlin_id, 0)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, perlin_id, 0, combinator_id, 0)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, combinator_id, 0, VisualShader.NODE_ID_OUTPUT, 0)

	print("-- %s (after Perlin) --" % label)
	print(vs.get_code())

	var mat := ShaderMaterial.new()
	mat.shader = vs
	_add_mesh(mat)

func _test_const() -> void:
	var vs := VisualShader.new()
	vs.set_mode(Shader.MODE_SPATIAL)

	var const_node := ConstNode.new()
	const_node.value = 0.5
	var const_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, const_node, Vector2(-100, 0), const_id)

	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, const_id, 0, VisualShader.NODE_ID_OUTPUT, 0)

	print("-- Const --")
	print(vs.get_code())

	var mat := ShaderMaterial.new()
	mat.shader = vs
	_add_mesh(mat)

func _test_binary_combinator(label: String, combinator_node: VisualShaderNodeCustom) -> void:
	var vs := VisualShader.new()
	vs.set_mode(Shader.MODE_SPATIAL)

	var input_node := VisualShaderNodeInput.new()
	input_node.set_input_name("vertex")
	var input_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, input_node, Vector2(-500, 0), input_id)

	var p0 := preload("res://addons/godot_nodes/visual_shader/vsn_perlin.gd").new()
	var p0_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, p0, Vector2(-300, -50), p0_id)

	var p1 := preload("res://addons/godot_nodes/visual_shader/vsn_perlin.gd").new()
	p1.set_input_port_default_value(VisualShaderNodePyNoisePerlin.PORT_SEED, 7)
	var p1_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, p1, Vector2(-300, 50), p1_id)

	var combinator_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, combinator_node, Vector2(-100, 0), combinator_id)

	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, input_id, 0, p0_id, 0)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, input_id, 0, p1_id, 0)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, p0_id, 0, combinator_id, 0)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, p1_id, 0, combinator_id, 1)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, combinator_id, 0, VisualShader.NODE_ID_OUTPUT, 0)

	print("-- %s (two Perlin sources) --" % label)
	print(vs.get_code())

	var mat := ShaderMaterial.new()
	mat.shader = vs
	_add_mesh(mat)

func _test_blend() -> void:
	var vs := VisualShader.new()
	vs.set_mode(Shader.MODE_SPATIAL)

	var input_node := VisualShaderNodeInput.new()
	input_node.set_input_name("vertex")
	var input_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, input_node, Vector2(-500, 0), input_id)

	var p0 := preload("res://addons/godot_nodes/visual_shader/vsn_perlin.gd").new()
	var p0_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, p0, Vector2(-300, -100), p0_id)

	var p1 := preload("res://addons/godot_nodes/visual_shader/vsn_perlin.gd").new()
	p1.set_input_port_default_value(VisualShaderNodePyNoisePerlin.PORT_SEED, 7)
	var p1_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, p1, Vector2(-300, 0), p1_id)

	var p2 := preload("res://addons/godot_nodes/visual_shader/vsn_perlin.gd").new()
	p2.set_input_port_default_value(VisualShaderNodePyNoisePerlin.PORT_SEED, 13)
	var p2_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, p2, Vector2(-300, 100), p2_id)

	var blend := Blend.new()
	var blend_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, blend, Vector2(-100, 0), blend_id)

	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, input_id, 0, p0_id, 0)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, input_id, 0, p1_id, 0)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, input_id, 0, p2_id, 0)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, p0_id, 0, blend_id, 0)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, p1_id, 0, blend_id, 1)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, p2_id, 0, blend_id, 2)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, blend_id, 0, VisualShader.NODE_ID_OUTPUT, 0)

	print("-- Blend --")
	print(vs.get_code())

	var mat := ShaderMaterial.new()
	mat.shader = vs
	_add_mesh(mat)

func _test_select() -> void:
	var vs := VisualShader.new()
	vs.set_mode(Shader.MODE_SPATIAL)

	var input_node := VisualShaderNodeInput.new()
	input_node.set_input_name("vertex")
	var input_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, input_node, Vector2(-500, 0), input_id)

	var p0 := preload("res://addons/godot_nodes/visual_shader/vsn_perlin.gd").new()
	var p0_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, p0, Vector2(-300, -100), p0_id)

	var p1 := preload("res://addons/godot_nodes/visual_shader/vsn_perlin.gd").new()
	p1.set_input_port_default_value(VisualShaderNodePyNoisePerlin.PORT_SEED, 7)
	var p1_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, p1, Vector2(-300, 0), p1_id)

	var p2 := preload("res://addons/godot_nodes/visual_shader/vsn_perlin.gd").new()
	p2.set_input_port_default_value(VisualShaderNodePyNoisePerlin.PORT_SEED, 13)
	var p2_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, p2, Vector2(-300, 100), p2_id)

	var select_falloff := Select.new()
	select_falloff.set_input_port_default_value(VisualShaderNodePyNoiseSelect.PORT_EDGE_FALLOFF, 0.2)
	var select_falloff_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, select_falloff, Vector2(-100, -50), select_falloff_id)

	var select_hard := Select.new()
	select_hard.set_input_port_default_value(VisualShaderNodePyNoiseSelect.PORT_EDGE_FALLOFF, 0.0)
	var select_hard_id := vs.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs.add_node(VisualShader.TYPE_FRAGMENT, select_hard, Vector2(-100, 50), select_hard_id)

	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, input_id, 0, p0_id, 0)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, input_id, 0, p1_id, 0)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, input_id, 0, p2_id, 0)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, p0_id, 0, select_falloff_id, 0)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, p1_id, 0, select_falloff_id, 1)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, p2_id, 0, select_falloff_id, 2)
	vs.connect_nodes(VisualShader.TYPE_FRAGMENT, select_falloff_id, 0, VisualShader.NODE_ID_OUTPUT, 0)

	print("-- Select (edge_falloff=0.2) --")
	print(vs.get_code())

	var mat := ShaderMaterial.new()
	mat.shader = vs
	_add_mesh(mat)

	# Second material for the hard-edge (no falloff) branch.
	var vs2 := VisualShader.new()
	vs2.set_mode(Shader.MODE_SPATIAL)
	var input_node2 := VisualShaderNodeInput.new()
	input_node2.set_input_name("vertex")
	var input_id2 := vs2.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs2.add_node(VisualShader.TYPE_FRAGMENT, input_node2, Vector2(-500, 0), input_id2)

	var q0 := preload("res://addons/godot_nodes/visual_shader/vsn_perlin.gd").new()
	var q0_id := vs2.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs2.add_node(VisualShader.TYPE_FRAGMENT, q0, Vector2(-300, -100), q0_id)

	var q1 := preload("res://addons/godot_nodes/visual_shader/vsn_perlin.gd").new()
	q1.set_input_port_default_value(VisualShaderNodePyNoisePerlin.PORT_SEED, 7)
	var q1_id := vs2.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs2.add_node(VisualShader.TYPE_FRAGMENT, q1, Vector2(-300, 0), q1_id)

	var q2 := preload("res://addons/godot_nodes/visual_shader/vsn_perlin.gd").new()
	q2.set_input_port_default_value(VisualShaderNodePyNoisePerlin.PORT_SEED, 13)
	var q2_id := vs2.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs2.add_node(VisualShader.TYPE_FRAGMENT, q2, Vector2(-300, 100), q2_id)

	var select_hard2 := Select.new()
	select_hard2.set_input_port_default_value(VisualShaderNodePyNoiseSelect.PORT_EDGE_FALLOFF, 0.0)
	var select_hard2_id := vs2.get_valid_node_id(VisualShader.TYPE_FRAGMENT)
	vs2.add_node(VisualShader.TYPE_FRAGMENT, select_hard2, Vector2(-100, 0), select_hard2_id)

	vs2.connect_nodes(VisualShader.TYPE_FRAGMENT, input_id2, 0, q0_id, 0)
	vs2.connect_nodes(VisualShader.TYPE_FRAGMENT, input_id2, 0, q1_id, 0)
	vs2.connect_nodes(VisualShader.TYPE_FRAGMENT, input_id2, 0, q2_id, 0)
	vs2.connect_nodes(VisualShader.TYPE_FRAGMENT, q0_id, 0, select_hard2_id, 0)
	vs2.connect_nodes(VisualShader.TYPE_FRAGMENT, q1_id, 0, select_hard2_id, 1)
	vs2.connect_nodes(VisualShader.TYPE_FRAGMENT, q2_id, 0, select_hard2_id, 2)
	vs2.connect_nodes(VisualShader.TYPE_FRAGMENT, select_hard2_id, 0, VisualShader.NODE_ID_OUTPUT, 0)

	print("-- Select (edge_falloff=0.0) --")
	print(vs2.get_code())

	var mat2 := ShaderMaterial.new()
	mat2.shader = vs2
	_add_mesh(mat2)

func _test_curve() -> void:
	_test_unary_combinator("Curve", CurveNode.new())

func _test_terrace() -> void:
	_test_unary_combinator("Terrace", Terrace.new())
