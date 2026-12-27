@tool
class_name VisualShaderNodePyNoiseWorldPosition
extends VisualShaderNodeCustom
## Outputs the current fragment's/vertex's true WORLD-SPACE position.
##
## Feed this into a generator node's `position` input instead of wiring
## a raw Input("vertex") node directly. Godot's built-in VERTEX means
## different things in different shader stages, and neither is world
## space:
##  - In the vertex() function, VERTEX is OBJECT/LOCAL space.
##  - In the fragment() function, VERTEX is VIEW space (camera-relative)!
##
## Wiring Input("vertex") straight into a noise node in the fragment
## graph (as pynoise_demo_material.tres originally did) makes the
## pattern appear to slide across the surface whenever the camera
## moves, because the "position" the noise sees is relative to the
## camera, not fixed in the world. This node does the correct
## transform for whichever stage it's placed in, so the pattern stays
## fixed in world space regardless of camera movement.

func _get_name() -> String:
	return "PyNoiseWorldPosition"

func _get_category() -> String:
	return "PyNoise"

func _get_description() -> String:
	return "True world-space position (fixes the classic 'VERTEX is view-space in fragment()' gotcha)."

func _get_input_port_count() -> int:
	return 0

func _get_input_port_name(_port: int) -> String:
	return ""

func _get_input_port_type(_port: int) -> int:
	return VisualShaderNode.PORT_TYPE_SCALAR

func _get_output_port_count() -> int:
	return 1

func _get_output_port_name(_port: int) -> String:
	return "world_position"

func _get_output_port_type(_port: int) -> int:
	return VisualShaderNode.PORT_TYPE_VECTOR_3D

func _get_code(_input_vars: Array[String], output_vars: Array[String], _mode: Shader.Mode, type: VisualShader.Type) -> String:
	if type == VisualShader.TYPE_VERTEX:
		return "%s = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\n" % output_vars[0]
	# Fragment and Light stages: VERTEX is view-space, convert back to world space.
	return "%s = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;\n" % output_vars[0]
