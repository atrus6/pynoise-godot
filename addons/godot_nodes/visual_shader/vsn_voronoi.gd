@tool
class_name VisualShaderNodePyNoiseVoronoi
extends VisualShaderNodeCustom
## Voronoi cell noise as a node in Godot's visual shader graph.
##
## Ported from pynoise.noisemodule.Voronoi. Takes a 3D position in and
## outputs a scalar: a per-cell random value, optionally biased by
## distance to the nearest seed point when enable_distance is on.
##
## All parameters are input ports: leave them unconnected to edit their
## default value directly on the node, or wire another node's output in
## to drive them dynamically.

const PORT_FREQUENCY := 1
const PORT_DISPLACEMENT := 2
const PORT_ENABLE_DISTANCE := 3
const PORT_SEED := 4

func _init() -> void:
	set_input_port_default_value(0, Vector3.ZERO)
	set_input_port_default_value(PORT_FREQUENCY, 1.0)
	set_input_port_default_value(PORT_DISPLACEMENT, 1.0)
	set_input_port_default_value(PORT_ENABLE_DISTANCE, false)
	set_input_port_default_value(PORT_SEED, 0)

func _get_name() -> String:
	return "PyNoiseVoronoi"

func _get_category() -> String:
	return "PyNoise"

func _get_description() -> String:
	return "Voronoi cell noise (ported from pynoise) -- cracked-mud/crystal-like patterns."

func _get_input_port_count() -> int:
	return 5

func _get_input_port_name(port: int) -> String:
	match port:
		0: return "position"
		PORT_FREQUENCY: return "frequency"
		PORT_DISPLACEMENT: return "displacement"
		PORT_ENABLE_DISTANCE: return "enable_distance"
		PORT_SEED: return "seed"
	return ""

func _get_input_port_type(port: int) -> int:
	match port:
		0: return VisualShaderNode.PORT_TYPE_VECTOR_3D
		PORT_ENABLE_DISTANCE: return VisualShaderNode.PORT_TYPE_BOOLEAN
		PORT_SEED: return VisualShaderNode.PORT_TYPE_SCALAR_INT
	return VisualShaderNode.PORT_TYPE_SCALAR

func _get_output_port_count() -> int:
	return 1

func _get_output_port_name(_port: int) -> String:
	return "value"

func _get_output_port_type(_port: int) -> int:
	return VisualShaderNode.PORT_TYPE_SCALAR

func _get_global_code(_mode: Shader.Mode) -> String:
	return "#include \"res://addons/godot_nodes/shaders/noise_common.gdshaderinc\"\n"

func _get_code(input_vars: Array[String], output_vars: Array[String], _mode: Shader.Mode, _type: VisualShader.Type) -> String:
	return "%s = noise_voronoi(%s, %s, %s, %s, %s);\n" % [
		output_vars[0],
		input_vars[0],
		input_vars[PORT_FREQUENCY],
		input_vars[PORT_DISPLACEMENT],
		input_vars[PORT_ENABLE_DISTANCE],
		input_vars[PORT_SEED],
	]
