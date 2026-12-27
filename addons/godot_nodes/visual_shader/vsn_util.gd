class_name PyNoiseVSNUtil
extends RefCounted
## Shared helpers for the PyNoise VisualShaderNodeCustom subclasses.

## Formats a float as a GLSL literal that always has a decimal point
## (Godot's shading language, like GLSL, rejects bare integer literals
## such as "1" where a float is expected).
static func glsl_float(value: float) -> String:
	return "%.8f" % value

static func glsl_int(value: int) -> String:
	return str(value)

static func glsl_bool(value: bool) -> String:
	return "true" if value else "false"

static func position_expr(input_vars: Array[String]) -> String:
	return input_vars[0] if input_vars[0] != "" else "vec3(0.0)"
