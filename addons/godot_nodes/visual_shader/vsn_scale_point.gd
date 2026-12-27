@tool
class_name VisualShaderNodePyNoiseScalePoint
extends VisualShaderNodeCustom
## Position-transform node: scales the incoming position before it
## reaches a generator node's position input. Ported from
## pynoise.noisemodule.ScalePoint. Chain this before e.g.
## VisualShaderNodePyNoisePerlin's position input.
##
## sx/sy/sz are input ports: leave them unconnected to edit their
## default value directly on the node, or wire another node's output in
## to drive them dynamically.

const PORT_SX := 1
const PORT_SY := 2
const PORT_SZ := 3

func _init() -> void:
	set_input_port_default_value(0, Vector3.ZERO)
	set_input_port_default_value(PORT_SX, 1.0)
	set_input_port_default_value(PORT_SY, 1.0)
	set_input_port_default_value(PORT_SZ, 1.0)

func _get_name() -> String:
	return "PyNoiseScalePoint"

func _get_category() -> String:
	return "PyNoise/Transform"

func _get_description() -> String:
	return "Scales position (x*sx, y*sy, z*sz) before a generator node (ported from pynoise)."

func _get_input_port_count() -> int:
	return 4

func _get_input_port_name(port: int) -> String:
	match port:
		0: return "position"
		PORT_SX: return "sx"
		PORT_SY: return "sy"
		PORT_SZ: return "sz"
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
	return "%s = %s * vec3(%s, %s, %s);\n" % [
		output_vars[0],
		input_vars[0],
		input_vars[PORT_SX],
		input_vars[PORT_SY],
		input_vars[PORT_SZ],
	]
