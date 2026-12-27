@tool
class_name VisualShaderNodePyNoiseExponent
extends VisualShaderNodeCustom
## Value-combinator node: maps value onto an exponential curve. Ported
## from pynoise.noisemodule.Exponent -- normalizes [-1, 1] to [0, 1],
## applies pow(), then rescales back.
##
## exponent is an input port: leave it unconnected to edit its default
## value directly on the node, or wire another node's output in.

const PORT_EXPONENT := 1

func _init() -> void:
	set_input_port_default_value(0, 0.0)
	set_input_port_default_value(PORT_EXPONENT, 1.0)

func _get_name() -> String:
	return "PyNoiseExponent"

func _get_category() -> String:
	return "PyNoise/Combine"

func _get_description() -> String:
	return "Maps value onto an exponential curve (ported from pynoise)."

func _get_input_port_count() -> int:
	return 2

func _get_input_port_name(port: int) -> String:
	match port:
		0: return "value"
		PORT_EXPONENT: return "exponent"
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
	return "%s = (pow(abs((%s + 1.0) / 2.0), %s) * 2.0) - 1.0;\n" % [
		output_vars[0],
		input_vars[0],
		input_vars[PORT_EXPONENT],
	]
