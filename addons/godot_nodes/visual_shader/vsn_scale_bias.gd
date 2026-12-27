@tool
class_name VisualShaderNodePyNoiseScaleBias
extends VisualShaderNodeCustom
## Value-combinator node: value * scale + bias. Ported from
## pynoise.noisemodule.ScaleBias.
##
## scale/bias are input ports: leave them unconnected to edit their
## default value directly on the node, or wire another node's output in
## to drive them dynamically.

const PORT_SCALE := 1
const PORT_BIAS := 2

func _init() -> void:
	set_input_port_default_value(0, 0.0)
	set_input_port_default_value(PORT_SCALE, 1.0)
	set_input_port_default_value(PORT_BIAS, 0.0)

func _get_name() -> String:
	return "PyNoiseScaleBias"

func _get_category() -> String:
	return "PyNoise/Combine"

func _get_description() -> String:
	return "value * scale + bias (ported from pynoise)."

func _get_input_port_count() -> int:
	return 3

func _get_input_port_name(port: int) -> String:
	match port:
		0: return "value"
		PORT_SCALE: return "scale"
		PORT_BIAS: return "bias"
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
	return "%s = (%s * %s) + %s;\n" % [
		output_vars[0],
		input_vars[0],
		input_vars[PORT_SCALE],
		input_vars[PORT_BIAS],
	]
