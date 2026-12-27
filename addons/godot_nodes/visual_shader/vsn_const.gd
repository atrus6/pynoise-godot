@tool
class_name VisualShaderNodePyNoiseConst
extends VisualShaderNodeCustom
## Generator node: outputs a fixed constant value regardless of position.
## Ported from pynoise.noisemodule.Const.
##
## Unlike most nodes in this addon, `value` is NOT an input port -- the
## original pynoise Const takes its value at construction time only, with
## no way to drive it dynamically, so it stays an Inspector-only @export
## baked as a GLSL literal at shader-generation time.

@export var value: float = 0.0

func _get_name() -> String:
	return "PyNoiseConst"

func _get_category() -> String:
	return "PyNoise"

func _get_description() -> String:
	return "Outputs a fixed constant value (ported from pynoise)."

func _get_input_port_count() -> int:
	return 0

func _get_input_port_name(_port: int) -> String:
	return ""

func _get_input_port_type(_port: int) -> int:
	return VisualShaderNode.PORT_TYPE_SCALAR

func _get_output_port_count() -> int:
	return 1

func _get_output_port_name(_port: int) -> String:
	return "value"

func _get_output_port_type(_port: int) -> int:
	return VisualShaderNode.PORT_TYPE_SCALAR

func _get_code(_input_vars: Array[String], output_vars: Array[String], _mode: Shader.Mode, _type: VisualShader.Type) -> String:
	return "%s = %s;\n" % [output_vars[0], PyNoiseVSNUtil.glsl_float(value)]
