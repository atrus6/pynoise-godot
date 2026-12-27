@tool
class_name VisualShaderNodePyNoiseRidgedMulti
extends VisualShaderNodeCustom
## Ridged multifractal noise as a node in Godot's visual shader graph.
##
## Ported from pynoise.noisemodule.RidgedMulti. Takes a 3D position in
## and outputs a scalar, typically in roughly [-1, 1] (can exceed it
## slightly depending on gain/offset), commonly used for mountain ridges.
##
## frequency/lacunarity/octaves/seed/exponent/offset/gain are input
## ports: leave them unconnected to edit their default value directly
## on the node, or wire another node's output in to drive them
## dynamically. `quality` stays an Inspector dropdown since it's a
## labeled mode selector.

const PORT_FREQUENCY := 1
const PORT_LACUNARITY := 2
const PORT_OCTAVES := 3
const PORT_SEED := 4
const PORT_EXPONENT := 5
const PORT_OFFSET := 6
const PORT_GAIN := 7

@export_enum("Fast:1", "Standard:2", "Best:3") var quality: int = 2

func _init() -> void:
	set_input_port_default_value(0, Vector3.ZERO)
	set_input_port_default_value(PORT_FREQUENCY, 1.0)
	set_input_port_default_value(PORT_LACUNARITY, 2.0)
	set_input_port_default_value(PORT_OCTAVES, 6)
	set_input_port_default_value(PORT_SEED, 0)
	set_input_port_default_value(PORT_EXPONENT, 1.0)
	set_input_port_default_value(PORT_OFFSET, 1.0)
	set_input_port_default_value(PORT_GAIN, 2.0)

func _get_name() -> String:
	return "PyNoiseRidgedMulti"

func _get_category() -> String:
	return "PyNoise"

func _get_description() -> String:
	return "Ridged multifractal noise (ported from pynoise) -- mountain-ridge-like terrain."

func _get_input_port_count() -> int:
	return 8

func _get_input_port_name(port: int) -> String:
	match port:
		0: return "position"
		PORT_FREQUENCY: return "frequency"
		PORT_LACUNARITY: return "lacunarity"
		PORT_OCTAVES: return "octaves"
		PORT_SEED: return "seed"
		PORT_EXPONENT: return "exponent"
		PORT_OFFSET: return "offset"
		PORT_GAIN: return "gain"
	return ""

func _get_input_port_type(port: int) -> int:
	match port:
		0: return VisualShaderNode.PORT_TYPE_VECTOR_3D
		PORT_OCTAVES, PORT_SEED: return VisualShaderNode.PORT_TYPE_SCALAR_INT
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
	return "%s = noise_ridged_multi_fbm(%s, %s, %s, %s, %s, %s, %s, %s, %d);\n" % [
		output_vars[0],
		input_vars[0],
		input_vars[PORT_OCTAVES],
		input_vars[PORT_FREQUENCY],
		input_vars[PORT_LACUNARITY],
		input_vars[PORT_SEED],
		input_vars[PORT_EXPONENT],
		input_vars[PORT_OFFSET],
		input_vars[PORT_GAIN],
		quality,
	]
