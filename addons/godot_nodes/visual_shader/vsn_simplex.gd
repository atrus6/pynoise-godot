@tool
class_name VisualShaderNodePyNoiseSimplex
extends VisualShaderNodeCustom
## Simplex fBm noise as a node in Godot's visual shader graph.
##
## Ported from pynoise.noisemodule.Simplex, with one deviation: pynoise
## derives its permutation table from numpy's RandomState(seed)
## .permutation(256), which isn't practical to reproduce bit-exact in a
## shader. This uses a fixed permutation table with `seed` folded in via
## XOR instead (see noise_common.gdshaderinc) -- correct simplex noise,
## seed-varying, but not numerically identical to pynoise for a given
## seed.
##
## frequency/lacunarity/octaves/persistence/seed are input ports: leave
## them unconnected to edit their default value directly on the node,
## or wire another node's output in to drive them dynamically.

const PORT_FREQUENCY := 1
const PORT_LACUNARITY := 2
const PORT_OCTAVES := 3
const PORT_PERSISTENCE := 4
const PORT_SEED := 5

func _init() -> void:
	set_input_port_default_value(0, Vector3.ZERO)
	set_input_port_default_value(PORT_FREQUENCY, 1.0)
	set_input_port_default_value(PORT_LACUNARITY, 2.0)
	set_input_port_default_value(PORT_OCTAVES, 6)
	set_input_port_default_value(PORT_PERSISTENCE, 0.5)
	set_input_port_default_value(PORT_SEED, 0)

func _get_name() -> String:
	return "PyNoiseSimplex"

func _get_category() -> String:
	return "PyNoise"

func _get_description() -> String:
	return "Simplex fBm noise (ported from pynoise; seed behavior approximated, see class doc)."

func _get_input_port_count() -> int:
	return 6

func _get_input_port_name(port: int) -> String:
	match port:
		0: return "position"
		PORT_FREQUENCY: return "frequency"
		PORT_LACUNARITY: return "lacunarity"
		PORT_OCTAVES: return "octaves"
		PORT_PERSISTENCE: return "persistence"
		PORT_SEED: return "seed"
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
	return "%s = noise_simplex_fbm(%s, %s, %s, %s, %s, %s);\n" % [
		output_vars[0],
		input_vars[0],
		input_vars[PORT_OCTAVES],
		input_vars[PORT_FREQUENCY],
		input_vars[PORT_LACUNARITY],
		input_vars[PORT_PERSISTENCE],
		input_vars[PORT_SEED],
	]
