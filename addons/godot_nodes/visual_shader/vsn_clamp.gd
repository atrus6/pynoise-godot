@tool
class_name VisualShaderNodePyNoiseClamp
extends VisualShaderNodeCustom
## Value-modifier node: clamps value to [lower_bound, upper_bound]. Ported
## from pynoise.noisemodule.Clamp.
##
## lower_bound/upper_bound are input ports: leave them unconnected to
## edit their default value directly on the node, or wire another node's
## output in to drive them dynamically.

const PORT_LOWER_BOUND := 1
const PORT_UPPER_BOUND := 2

func _init() -> void:
	set_input_port_default_value(0, 0.0)
	set_input_port_default_value(PORT_LOWER_BOUND, -1.0)
	set_input_port_default_value(PORT_UPPER_BOUND, 1.0)

func _get_name() -> String:
	return "PyNoiseClamp"

func _get_category() -> String:
	return "PyNoise/Combine"

func _get_description() -> String:
	return "Clamps value to [lower_bound, upper_bound] (ported from pynoise)."

func _get_input_port_count() -> int:
	return 3

func _get_input_port_name(port: int) -> String:
	match port:
		0: return "value"
		PORT_LOWER_BOUND: return "lower_bound"
		PORT_UPPER_BOUND: return "upper_bound"
	return ""

func _get_input_port_type(_port: int) -> int:
	return VisualShaderNode.PORT_TYPE_SCALAR

func _get_output_port_count() -> int:
	return 1

func _get_output_port_name(_port: int) -> String:
	return "value"

func _get_output_port_type(_port: int) -> int:
	return VisualShaderNode.PORT_TYPE_SCALAR

func _get_code(input_vars: Array[String], output_vars: Array[String], _mode: Shader.Mode, _type: VisualShader.Type) -> String:
	return "%s = clamp(%s, %s, %s);\n" % [
		output_vars[0],
		input_vars[0],
		input_vars[PORT_LOWER_BOUND],
		input_vars[PORT_UPPER_BOUND],
	]
