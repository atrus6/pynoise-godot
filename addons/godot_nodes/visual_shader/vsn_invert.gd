@tool
class_name VisualShaderNodePyNoiseInvert
extends VisualShaderNodeCustom
## Value-modifier node: outputs the negation of value. Ported from
## pynoise.noisemodule.Invert.

func _init() -> void:
	set_input_port_default_value(0, 0.0)

func _get_name() -> String:
	return "PyNoiseInvert"

func _get_category() -> String:
	return "PyNoise/Combine"

func _get_description() -> String:
	return "Outputs the negation of value (ported from pynoise)."

func _get_input_port_count() -> int:
	return 1

func _get_input_port_name(_port: int) -> String:
	return "value"

func _get_input_port_type(_port: int) -> int:
	return VisualShaderNode.PORT_TYPE_SCALAR

func _get_output_port_count() -> int:
	return 1

func _get_output_port_name(_port: int) -> String:
	return "value"

func _get_output_port_type(_port: int) -> int:
	return VisualShaderNode.PORT_TYPE_SCALAR

func _get_code(input_vars: Array[String], output_vars: Array[String], _mode: Shader.Mode, _type: VisualShader.Type) -> String:
	return "%s = -(%s);\n" % [output_vars[0], input_vars[0]]
