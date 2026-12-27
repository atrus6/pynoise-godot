@tool
class_name VisualShaderNodePyNoisePower
extends VisualShaderNodeCustom
## Value-combiner node: outputs pow(value0, value1). Ported from
## pynoise.noisemodule.Power.
##
## Like the pynoise/libnoise original, this is a raw pow() with no domain
## clamping: a negative value0 with a non-integer value1 is undefined
## behavior in GLSL (typically NaN), same as it is in C++/Python.

func _init() -> void:
	set_input_port_default_value(0, 1.0)
	set_input_port_default_value(1, 1.0)

func _get_name() -> String:
	return "PyNoisePower"

func _get_category() -> String:
	return "PyNoise/Combine"

func _get_description() -> String:
	return "Outputs pow(value0, value1) (ported from pynoise)."

func _get_input_port_count() -> int:
	return 2

func _get_input_port_name(port: int) -> String:
	match port:
		0: return "value0"
		1: return "value1"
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
	return "%s = pow(%s, %s);\n" % [output_vars[0], input_vars[0], input_vars[1]]
