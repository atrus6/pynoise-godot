@tool
class_name VisualShaderNodePyNoiseRotatePoint
extends VisualShaderNodeCustom
## Position-transform node: rotates the incoming position around the
## origin before it reaches a generator node's position input. Ported
## from pynoise.noisemodule.RotatePoint (right-handed: xAngle increases
## to the right, yAngle increases upwards, zAngle increases inward).
##
## x_angle/y_angle/z_angle (in degrees) are input ports: leave them
## unconnected to edit their default value directly on the node, or
## wire another node's output in to drive them dynamically (e.g.
## animate rotation over time). Since the angle can now vary at
## runtime, the rotation matrix is built in GLSL itself rather than
## precomputed once in GDScript.

const PORT_X_ANGLE := 1
const PORT_Y_ANGLE := 2
const PORT_Z_ANGLE := 3

func _init() -> void:
	set_input_port_default_value(0, Vector3.ZERO)
	set_input_port_default_value(PORT_X_ANGLE, 0.0)
	set_input_port_default_value(PORT_Y_ANGLE, 0.0)
	set_input_port_default_value(PORT_Z_ANGLE, 0.0)

func _get_name() -> String:
	return "PyNoiseRotatePoint"

func _get_category() -> String:
	return "PyNoise/Transform"

func _get_description() -> String:
	return "Rotates position around the origin before a generator node (ported from pynoise)."

func _get_input_port_count() -> int:
	return 4

func _get_input_port_name(port: int) -> String:
	match port:
		0: return "position"
		PORT_X_ANGLE: return "x_angle"
		PORT_Y_ANGLE: return "y_angle"
		PORT_Z_ANGLE: return "z_angle"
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
	return """
	{
		float x_cos = cos(radians(%s));
		float y_cos = cos(radians(%s));
		float z_cos = cos(radians(%s));

		float x_sin = sin(radians(%s));
		float y_sin = sin(radians(%s));
		float z_sin = sin(radians(%s));

		float x1a = y_sin * x_sin * z_sin + y_cos * z_cos;
		float y1a = x_cos * z_sin;
		float z1a = y_sin * z_cos - y_cos * y_sin * z_sin;

		float x2a = y_sin * x_sin * z_cos - y_cos * z_sin;
		float y2a = x_cos * z_cos;
		float z2a = -y_cos * x_sin * z_cos - y_sin * z_sin;

		float x3a = -y_sin * x_cos;
		float y3a = x_sin;
		float z3a = y_cos * x_cos;

		vec3 p = %s;
		%s = vec3(
			(x1a * p.x) + (y1a * p.y) + (z1a * p.z),
			(x2a * p.x) + (y2a * p.y) + (z2a * p.z),
			(x3a * p.x) + (y3a * p.y) + (z3a * p.z)
		);
	}
	""" % [
		input_vars[PORT_X_ANGLE], input_vars[PORT_Y_ANGLE], input_vars[PORT_Z_ANGLE],
		input_vars[PORT_X_ANGLE], input_vars[PORT_Y_ANGLE], input_vars[PORT_Z_ANGLE],
		input_vars[0],
		output_vars[0],
	]
