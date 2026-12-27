@tool
class_name VisualShaderNodePyNoiseTurbulence
extends VisualShaderNodeCustom
## Position-transform node: randomly displaces the incoming position
## using three internal Perlin evaluations before it reaches a
## generator node's position input. Ported from
## pynoise.noisemodule.Turbulence.
##
## pynoise builds three identically-configured Perlin sub-modules
## (frequency=frequency, octaves=roughness, seed=seed, and Perlin's own
## defaults for lacunarity=2/persistence=0.5/quality=std) and evaluates
## each at a different fixed coordinate offset -- reproduced here via
## three noise_perlin_fbm calls rather than three separate node
## instances.
##
## frequency/power/roughness/seed are input ports: leave them
## unconnected to edit their default value directly on the node, or
## wire another node's output in to drive them dynamically.

const PORT_FREQUENCY := 1
const PORT_POWER := 2
const PORT_ROUGHNESS := 3
const PORT_SEED := 4

func _init() -> void:
	set_input_port_default_value(0, Vector3.ZERO)
	set_input_port_default_value(PORT_FREQUENCY, 1.0)
	set_input_port_default_value(PORT_POWER, 1.0)
	set_input_port_default_value(PORT_ROUGHNESS, 3)
	set_input_port_default_value(PORT_SEED, 0)

func _get_name() -> String:
	return "PyNoiseTurbulence"

func _get_category() -> String:
	return "PyNoise/Transform"

func _get_description() -> String:
	return "Randomly displaces position before a generator node (ported from pynoise)."

func _get_input_port_count() -> int:
	return 5

func _get_input_port_name(port: int) -> String:
	match port:
		0: return "position"
		PORT_FREQUENCY: return "frequency"
		PORT_POWER: return "power"
		PORT_ROUGHNESS: return "roughness"
		PORT_SEED: return "seed"
	return ""

func _get_input_port_type(port: int) -> int:
	match port:
		0: return VisualShaderNode.PORT_TYPE_VECTOR_3D
		PORT_ROUGHNESS, PORT_SEED: return VisualShaderNode.PORT_TYPE_SCALAR_INT
	return VisualShaderNode.PORT_TYPE_SCALAR

func _get_output_port_count() -> int:
	return 1

func _get_output_port_name(_port: int) -> String:
	return "position"

func _get_output_port_type(_port: int) -> int:
	return VisualShaderNode.PORT_TYPE_VECTOR_3D

func _get_global_code(_mode: Shader.Mode) -> String:
	return "#include \"res://addons/godot_nodes/shaders/noise_common.gdshaderinc\"\n"

func _get_code(input_vars: Array[String], output_vars: Array[String], _mode: Shader.Mode, _type: VisualShader.Type) -> String:
	var pos := input_vars[0]
	var f := input_vars[PORT_FREQUENCY]
	var pw := input_vars[PORT_POWER]
	var roughness := input_vars[PORT_ROUGHNESS]
	@warning_ignore("shadowed_global_identifier")
	var seed := input_vars[PORT_SEED]

	return """
	{
		vec3 p0 = %s + vec3(12414.0 / 65536.0, 65124.0 / 65536.0, 31337.0 / 65536.0);
		vec3 p1 = %s + vec3(26519.0 / 65536.0, 18128.0 / 65536.0, 60493.0 / 65536.0);
		vec3 p2 = %s + vec3(53820.0 / 65536.0, 11213.0 / 65536.0, 44845.0 / 65536.0);

		float dx = noise_perlin_fbm(p0, %s, %s, 2.0, 0.5, %s, 2);
		float dy = noise_perlin_fbm(p1, %s, %s, 2.0, 0.5, %s, 2);
		float dz = noise_perlin_fbm(p2, %s, %s, 2.0, 0.5, %s, 2);

		%s = %s + (vec3(dx, dy, dz) * %s);
	}
	""" % [
		pos, pos, pos,
		roughness, f, seed,
		roughness, f, seed,
		roughness, f, seed,
		output_vars[0], pos, pw,
	]
