@tool
class_name VisualShaderNodePyNoiseTimeOffset
extends VisualShaderNodeCustom
## Position-transform node: slides the incoming position along a
## direction over time, using Godot's built-in TIME. Chain this before
## a generator node's position input to animate the noise (scrolling
## clouds, flowing lava, rippling water, etc.) -- the standard trick for
## animating 3D noise, since there's no true 4D noise here.
##
## Godot's built-in Input node (set its Name to "time") already exposes
## raw TIME as a scalar if that's all you need; this node exists for the
## common case of actually using it to move through the noise field,
## saving you from wiring Input("time") into a Multiply+Add pair by
## hand.
##
## position/speed_x/speed_y/speed_z are input ports: leave them
## unconnected to edit their default value directly on the node, or
## wire another node's output in (e.g. to vary scroll speed at
## runtime).

const PORT_SPEED_X := 1
const PORT_SPEED_Y := 2
const PORT_SPEED_Z := 3

func _init() -> void:
	set_input_port_default_value(0, Vector3.ZERO)
	set_input_port_default_value(PORT_SPEED_X, 0.0)
	set_input_port_default_value(PORT_SPEED_Y, 0.0)
	set_input_port_default_value(PORT_SPEED_Z, 1.0)

func _get_name() -> String:
	return "PyNoiseTimeOffset"

func _get_category() -> String:
	return "PyNoise/Transform"

func _get_description() -> String:
	return "Slides position over time (position + TIME * speed) -- animates a noise chain placed after it."

func _get_input_port_count() -> int:
	return 4

func _get_input_port_name(port: int) -> String:
	match port:
		0: return "position"
		PORT_SPEED_X: return "speed_x"
		PORT_SPEED_Y: return "speed_y"
		PORT_SPEED_Z: return "speed_z"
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
	return "%s = %s + (TIME * vec3(%s, %s, %s));\n" % [
		output_vars[0],
		input_vars[0],
		input_vars[PORT_SPEED_X],
		input_vars[PORT_SPEED_Y],
		input_vars[PORT_SPEED_Z],
	]
