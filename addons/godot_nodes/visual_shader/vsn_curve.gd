@tool
class_name VisualShaderNodePyNoiseCurve
extends VisualShaderNodeCustom
## Value-combinator node: maps value onto an arbitrary cubic-interpolated
## curve, defined by control points (input, output). Ported from
## pynoise.noisemodule.Curve. Needs at least 4 points (unsorted input is
## fine -- sorted by input_values here, mirroring pynoise's SortedDict).
##
## Unlike pynoise's dynamically-sized control_points dict, the points
## here are two parallel exported arrays and get baked as GLSL literals
## at shader-generation time (this node isn't runtime-configurable the
## way octaves/seed are -- editing the arrays just regenerates the
## shader, same as any other exported property).

@export var input_values: PackedFloat32Array = PackedFloat32Array([-1.0, -0.5, 0.5, 1.0])
@export var output_values: PackedFloat32Array = PackedFloat32Array([-1.0, -0.5, 0.5, 1.0])

func _get_name() -> String:
	return "PyNoiseCurve"

func _get_category() -> String:
	return "PyNoise/Combine"

func _get_description() -> String:
	return "Maps value onto a cubic-interpolated curve (ported from pynoise). Needs >= 4 points."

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

func _get_global_code(_mode: Shader.Mode) -> String:
	return "#include \"res://addons/godot_nodes/shaders/noise_common.gdshaderinc\"\n"

func _sorted_points() -> Array:
	var n: int = min(input_values.size(), output_values.size())
	var pairs: Array[Vector2] = []
	for i in n:
		pairs.append(Vector2(input_values[i], output_values[i]))
	pairs.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	return pairs

func _get_code(input_vars: Array[String], output_vars: Array[String], _mode: Shader.Mode, _type: VisualShader.Type) -> String:
	var value_expr := input_vars[0] if input_vars[0] != "" else "0.0"
	var pairs := _sorted_points()
	var n := pairs.size()

	if n < 4:
		return "%s = %s;\n" % [output_vars[0], value_expr]

	var keys_glsl: Array[String] = []
	var vals_glsl: Array[String] = []
	for p: Vector2 in pairs:
		keys_glsl.append(PyNoiseVSNUtil.glsl_float(p.x))
		vals_glsl.append(PyNoiseVSNUtil.glsl_float(p.y))

	var last := n - 1

	return """
	{
		float value = %s;
		float keys[%d] = float[%d](%s);
		float vals[%d] = float[%d](%s);

		int idx = %d;
		for (int i = 0; i < %d; i++) {
			if (value < keys[i]) { idx = i; break; }
		}

		int index0 = clamp(idx - 2, 0, %d);
		int index1 = clamp(idx - 1, 0, %d);
		int index2 = clamp(idx,     0, %d);
		int index3 = clamp(idx + 1, 0, %d);

		if (index1 == index2) {
			%s = vals[index2];
		} else {
			float input0 = keys[index1];
			float input1 = keys[index2];
			float alpha = (value - input0) / (input1 - input0);
			%s = noise_cubic_interp(vals[index0], vals[index1], vals[index2], vals[index3], alpha);
		}
	}
	""" % [
		value_expr,
		n, n, ", ".join(keys_glsl),
		n, n, ", ".join(vals_glsl),
		last, n,
		last, last, last, last,
		output_vars[0],
		output_vars[0],
	]
