@tool
class_name VisualShaderNodePyNoiseBlend
extends VisualShaderNodeCustom
## Value-combinator node: linearly interpolates value0 and value1, using
## the alpha input (remapped from [-1, 1] to [0, 1]) as the blend
## weight. Ported from pynoise.noisemodule.Blend.

func _get_name() -> String:
	return "PyNoiseBlend"

func _get_category() -> String:
	return "PyNoise/Combine"

func _get_description() -> String:
	return "Blends value0/value1 using alpha remapped from [-1, 1] to [0, 1] (ported from pynoise)."

func _get_input_port_count() -> int:
	return 3

func _get_input_port_name(port: int) -> String:
	match port:
		0: return "value0"
		1: return "value1"
		2: return "alpha"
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
	var v0 := input_vars[0] if input_vars[0] != "" else "0.0"
	var v1 := input_vars[1] if input_vars[1] != "" else "0.0"
	var alpha_src := input_vars[2] if input_vars[2] != "" else "0.0"

	return "%s = mix(%s, %s, (%s + 1.0) / 2.0);\n" % [output_vars[0], v0, v1, alpha_src]
