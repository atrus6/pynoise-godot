@tool
class_name VisualShaderNodePyNoiseTerrace
extends VisualShaderNodeCustom
## Value-combinator node: maps value onto a terrace-forming curve
## defined by control points (each a single value, sorted ascending).
## Ported from pynoise.noisemodule.Terrace. Needs at least 2 points.
##
## control_points can't be an input port -- VisualShader has no array
## port type -- so it stays an Inspector-only @export, baked as a GLSL
## literal at shader-generation time. invert_terraces IS a port: leave
## it unconnected to flip it directly on the node, or wire a boolean
## expression in.

const PORT_INVERT_TERRACES := 1

@export var control_points: PackedFloat32Array = PackedFloat32Array([-1.0, 0.0, 1.0])

func _init() -> void:
	set_input_port_default_value(0, 0.0)
	set_input_port_default_value(PORT_INVERT_TERRACES, false)

func _get_name() -> String:
	return "PyNoiseTerrace"

func _get_category() -> String:
	return "PyNoise/Combine"

func _get_description() -> String:
	return "Maps value onto a terrace-forming curve (ported from pynoise). Needs >= 2 points."

func _get_input_port_count() -> int:
	return 2

func _get_input_port_name(port: int) -> String:
	match port:
		0: return "value"
		PORT_INVERT_TERRACES: return "invert_terraces"
	return ""

func _get_input_port_type(port: int) -> int:
	if port == PORT_INVERT_TERRACES:
		return VisualShaderNode.PORT_TYPE_BOOLEAN
	return VisualShaderNode.PORT_TYPE_SCALAR

func _get_output_port_count() -> int:
	return 1

func _get_output_port_name(_port: int) -> String:
	return "value"

func _get_output_port_type(_port: int) -> int:
	return VisualShaderNode.PORT_TYPE_SCALAR

func _sorted_points() -> PackedFloat32Array:
	var pts := control_points.duplicate()
	pts.sort()
	return pts

func _get_code(input_vars: Array[String], output_vars: Array[String], _mode: Shader.Mode, _type: VisualShader.Type) -> String:
	var value_expr := input_vars[0]
	var invert_expr := input_vars[PORT_INVERT_TERRACES]
	var pts := _sorted_points()
	var n := pts.size()

	if n < 2:
		return "%s = %s;\n" % [output_vars[0], value_expr]

	var pts_glsl: Array[String] = []
	for v: float in pts:
		pts_glsl.append(PyNoiseVSNUtil.glsl_float(v))

	var last := n - 1

	return """
	{
		float value = %s;
		float pts[%d] = float[%d](%s);

		int idx = %d;
		for (int i = 0; i < %d; i++) {
			if (value < pts[i]) { idx = i; break; }
		}

		int index0 = clamp(idx - 1, 0, %d);
		int index1 = clamp(idx,     0, %d);

		if (index0 == index1) {
			%s = pts[index1];
		} else {
			float value0 = pts[index0];
			float value1 = pts[index1];
			float alpha = (value - value0) / (value1 - value0);
			if (%s) {
				alpha = 1.0 - alpha;
				float tmp = value0;
				value0 = value1;
				value1 = tmp;
			}
			alpha *= alpha;
			%s = mix(value0, value1, alpha);
		}
	}
	""" % [
		value_expr,
		n, n, ", ".join(pts_glsl),
		last, n,
		last, last,
		output_vars[0],
		invert_expr,
		output_vars[0],
	]
