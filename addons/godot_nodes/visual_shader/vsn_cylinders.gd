@tool
class_name VisualShaderNodePyNoiseCylinders
extends VisualShaderNodeCustom
## Concentric cylinders around the y axis, as a node in Godot's visual
## shader graph. Ported from pynoise.noisemodule.Cylinders.
##
## frequency is an input port: leave it unconnected to edit its default
## value directly on the node, or wire another node's output in.

const PORT_FREQUENCY := 1

func _init() -> void:
	set_input_port_default_value(0, Vector3.ZERO)
	set_input_port_default_value(PORT_FREQUENCY, 1.0)

func _get_name() -> String:
	return "PyNoiseCylinders"

func _get_category() -> String:
	return "PyNoise"

func _get_description() -> String:
	return "Concentric cylinders around the y axis (ported from pynoise)."

func _get_input_port_count() -> int:
	return 2

func _get_input_port_name(port: int) -> String:
	match port:
		0: return "position"
		PORT_FREQUENCY: return "frequency"
	return ""

func _get_input_port_type(port: int) -> int:
	if port == 0:
		return VisualShaderNode.PORT_TYPE_VECTOR_3D
	return VisualShaderNode.PORT_TYPE_SCALAR

func _get_output_port_count() -> int:
	return 1

func _get_output_port_name(_port: int) -> String:
	return "value"

func _get_output_port_type(_port: int) -> int:
	return VisualShaderNode.PORT_TYPE_SCALAR

func _get_global_code(_mode: Shader.Mode) -> String:
	return "#include \"res://addons/godot_nodes/shaders/noise_common.gdshaderinc\"\n"

func _get_code(input_vars: Array[String], output_vars: Array[String], _mode: Shader.Mode, _type: VisualShader.Type) -> String:
	return "%s = noise_cylinders(%s, %s);\n" % [
		output_vars[0],
		input_vars[0],
		input_vars[PORT_FREQUENCY],
	]
