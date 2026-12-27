@tool
class_name VisualShaderNodePyNoiseSelect
extends VisualShaderNodeCustom
## Value-combinator node: outputs value0 or value1 depending on where
## the control input falls relative to [lower_bound, upper_bound], with
## an optional smoothed transition (edge_falloff). Ported from
## pynoise.noisemodule.Select.
##
## edge_falloff/lower_bound/upper_bound are input ports: leave them
## unconnected to edit their default value directly on the node, or
## wire another node's output in to drive them dynamically. Unlike the
## Python original (which picks between two code paths based on
## edge_falloff at construction time), the choice here is a runtime
## GLSL `if`, since edge_falloff may now be a dynamically wired value
## rather than a fixed constant.

const PORT_EDGE_FALLOFF := 3
const PORT_LOWER_BOUND := 4
const PORT_UPPER_BOUND := 5

func _init() -> void:
	set_input_port_default_value(0, 0.0)
	set_input_port_default_value(1, 0.0)
	set_input_port_default_value(2, 0.0)
	set_input_port_default_value(PORT_EDGE_FALLOFF, 0.0)
	set_input_port_default_value(PORT_LOWER_BOUND, -1.0)
	set_input_port_default_value(PORT_UPPER_BOUND, 1.0)

func _get_name() -> String:
	return "PyNoiseSelect"

func _get_category() -> String:
	return "PyNoise/Combine"

func _get_description() -> String:
	return "Selects value0 or value1 based on control, with optional smoothed edges (ported from pynoise)."

func _get_input_port_count() -> int:
	return 6

func _get_input_port_name(port: int) -> String:
	match port:
		0: return "value0"
		1: return "value1"
		2: return "control"
		PORT_EDGE_FALLOFF: return "edge_falloff"
		PORT_LOWER_BOUND: return "lower_bound"
		PORT_UPPER_BOUND: return "upper_bound"
	return ""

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

func _get_code(input_vars: Array[String], output_vars: Array[String], _mode: Shader.Mode, _type: VisualShader.Type) -> String:
	var v0 := input_vars[0]
	var v1 := input_vars[1]
	var control := input_vars[2]
	var edge_falloff := input_vars[PORT_EDGE_FALLOFF]
	var lower_bound := input_vars[PORT_LOWER_BOUND]
	var upper_bound := input_vars[PORT_UPPER_BOUND]
	var out := output_vars[0]

	return """
	{
		float control_value = %s;
		float v0 = %s;
		float v1 = %s;
		float lower_bound = %s;
		float upper_bound = %s;
		float edge_falloff = %s;

		if (edge_falloff > 0.0) {
			if (control_value < (lower_bound - edge_falloff)) {
				%s = v0;
			} else if (control_value < (lower_bound + edge_falloff)) {
				float lower_curve = lower_bound - edge_falloff;
				float upper_curve = lower_bound + edge_falloff;
				float alpha = noise_scurve3((control_value - lower_curve) / (upper_curve - lower_curve));
				%s = mix(v0, v1, alpha);
			} else if (control_value < (upper_bound - edge_falloff)) {
				%s = v1;
			} else if (control_value < (upper_bound + edge_falloff)) {
				float lower_curve = upper_bound - edge_falloff;
				float upper_curve = upper_bound + edge_falloff;
				float alpha = noise_scurve3((control_value - lower_curve) / (upper_curve - lower_curve));
				%s = mix(v1, v0, alpha);
			} else {
				%s = v0;
			}
		} else {
			if (control_value < lower_bound || control_value > upper_bound) {
				%s = v0;
			} else {
				%s = v1;
			}
		}
	}
	""" % [
		control, v0, v1, lower_bound, upper_bound, edge_falloff,
		out, out, out, out, out, out, out,
	]
