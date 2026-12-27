@tool
class_name VisualShaderNodePyNoiseCheckerboard
extends VisualShaderNodeCustom
## Checkerboard pattern, as a node in Godot's visual shader graph.
## Ported from pynoise.noisemodule.Checkerboard. No parameters; like the
## original, this does not scale by frequency (see noise_checkerboard
## in noise_common.gdshaderinc).

func _get_name() -> String:
	return "PyNoiseCheckerboard"

func _get_category() -> String:
	return "PyNoise"

func _get_description() -> String:
	return "Checkerboard pattern (ported from pynoise)."

func _get_input_port_count() -> int:
	return 1

func _get_input_port_name(_port: int) -> String:
	return "position"

func _get_input_port_type(_port: int) -> int:
	return VisualShaderNode.PORT_TYPE_VECTOR_3D

func _get_output_port_count() -> int:
	return 1

func _get_output_port_name(_port: int) -> String:
	return "value"

func _get_output_port_type(_port: int) -> int:
	return VisualShaderNode.PORT_TYPE_SCALAR

func _get_global_code(_mode: Shader.Mode) -> String:
	return "#include \"res://addons/godot_nodes/shaders/noise_common.gdshaderinc\"\n"

func _get_code(input_vars: Array[String], output_vars: Array[String], _mode: Shader.Mode, _type: VisualShader.Type) -> String:
	return "%s = noise_checkerboard(%s);\n" % [
		output_vars[0],
		PyNoiseVSNUtil.position_expr(input_vars),
	]
