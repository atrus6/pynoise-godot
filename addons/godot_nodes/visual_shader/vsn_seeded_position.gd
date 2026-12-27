@tool
class_name VisualShaderNodePyNoiseSeededPosition
extends VisualShaderNodeCustom
## Outputs a stable position for feeding into a generator node's
## `position` input.
##
## Unlike PyNoiseWorldPosition (true world-space -- correct fix for the
## "pattern slides when the camera moves" bug, but the pattern still
## slides across the surface if you move or rotate the OBJECT, since
## world position changes with it), this uses OBJECT-SPACE (local)
## position: fixed to the mesh's own surface no matter where the object
## is placed, rotated, or how the camera moves.
##
## `seed` shifts the sampled coordinate space by a large, deterministic,
## per-seed offset (reusing the same value-noise hash
## pynoise.noisemodule.Voronoi uses), so multiple instances/materials
## sharing one mesh can get visually distinct noise without having to
## fake it by moving objects apart in the world.

const PORT_SEED := 0

func _init() -> void:
	set_input_port_default_value(PORT_SEED, 0)

func _get_name() -> String:
	return "PyNoiseSeededPosition"

func _get_category() -> String:
	return "PyNoise"

func _get_description() -> String:
	return "Stable per-seed position: fixed to the object's own surface, independent of camera movement and world placement."

func _get_input_port_count() -> int:
	return 1

func _get_input_port_name(_port: int) -> String:
	return "seed"

func _get_input_port_type(_port: int) -> int:
	return VisualShaderNode.PORT_TYPE_SCALAR_INT

func _get_output_port_count() -> int:
	return 1

func _get_output_port_name(_port: int) -> String:
	return "position"

func _get_output_port_type(_port: int) -> int:
	return VisualShaderNode.PORT_TYPE_VECTOR_3D

func _get_global_code(_mode: Shader.Mode) -> String:
	return "#include \"res://addons/godot_nodes/shaders/noise_common.gdshaderinc\"\n"

func _get_code(input_vars: Array[String], output_vars: Array[String], _mode: Shader.Mode, type: VisualShader.Type) -> String:
	@warning_ignore("shadowed_global_identifier")
	var seed := input_vars[PORT_SEED]

	var local_pos_expr: String
	if type == VisualShader.TYPE_VERTEX:
		# VERTEX is already object/local space in the vertex stage.
		local_pos_expr = "VERTEX"
	else:
		# VERTEX is view-space in fragment/light; undo the view
		# transform (back to world space) then the model transform
		# (back to object/local space).
		local_pos_expr = "(inverse(MODEL_MATRIX) * INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz"

	return """
	{
		vec3 local_pos = %s;
		vec3 seed_offset = vec3(
			noise_value_3d(0, 0, 0, %s) * 1000.0,
			noise_value_3d(0, 0, 0, %s + 1) * 1000.0,
			noise_value_3d(0, 0, 0, %s + 2) * 1000.0
		);
		%s = local_pos + seed_offset;
	}
	""" % [local_pos_expr, seed, seed, seed, output_vars[0]]
