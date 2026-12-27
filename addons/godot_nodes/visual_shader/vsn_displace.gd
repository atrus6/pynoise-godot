@tool
class_name VisualShaderNodePyNoiseDisplace
extends VisualShaderNodeCustom
## Position-transform node: displaces the incoming position by three
## scalar amounts before it reaches a generator node's position input.
## Ported from pynoise.noisemodule.Displace.
##
## pynoise's Displace evaluates three source modules at the ORIGINAL
## position to get the x/y/z displacement amounts, then evaluates a
## fourth source module at the displaced position. In a node graph, that
## means: wire the same position into this node's `position` input AND
## into whatever generator nodes feed `dx`/`dy`/`dz`, then feed this
## node's output into the position input of the module you want
## displaced.

func _get_name() -> String:
	return "PyNoiseDisplace"

func _get_category() -> String:
	return "PyNoise/Transform"

func _get_description() -> String:
	return "Displaces position by (dx, dy, dz) before a generator node (ported from pynoise)."

func _get_input_port_count() -> int:
	return 4

func _get_input_port_name(port: int) -> String:
	match port:
		0: return "position"
		1: return "dx"
		2: return "dy"
		3: return "dz"
	return ""

func _get_input_port_type(port: int) -> int:
	if port == 0:
		return VisualShaderNode.PORT_TYPE_VECTOR_3D
	return VisualShaderNode.PORT_TYPE_SCALAR

func _get_output_port_count() -> int:
	return 1

func _get_output_port_name(_port: int) -> String:
	return "position"

func _get_output_port_type(_port: int) -> int:
	return VisualShaderNode.PORT_TYPE_VECTOR_3D

func _get_code(input_vars: Array[String], output_vars: Array[String], _mode: Shader.Mode, _type: VisualShader.Type) -> String:
	var pos := PyNoiseVSNUtil.position_expr(input_vars)
	var dx := input_vars[1] if input_vars[1] != "" else "0.0"
	var dy := input_vars[2] if input_vars[2] != "" else "0.0"
	var dz := input_vars[3] if input_vars[3] != "" else "0.0"

	return "%s = %s + vec3(%s, %s, %s);\n" % [output_vars[0], pos, dx, dy, dz]
