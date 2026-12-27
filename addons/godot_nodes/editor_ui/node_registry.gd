class_name PyNoiseNodeRegistry
extends RefCounted
## Registry of every VisualShaderNodePyNoise* node type, for populating the
## runtime graph editor's "Add Node" menu (addons/godot_nodes/editor_ui/).
##
## Unlike the VisualShader picker (which finds VisualShaderNodeCustom
## subclasses automatically via Godot's global class_name scan), this list
## is manually maintained -- the graph editor has no equivalent scan
## available to it at runtime. When adding a new node type, add its script
## path here too.

const NODE_SCRIPT_PATHS: Array[String] = [
	"res://addons/godot_nodes/visual_shader/vsn_abs.gd",
	"res://addons/godot_nodes/visual_shader/vsn_add.gd",
	"res://addons/godot_nodes/visual_shader/vsn_billow.gd",
	"res://addons/godot_nodes/visual_shader/vsn_blend.gd",
	"res://addons/godot_nodes/visual_shader/vsn_checkerboard.gd",
	"res://addons/godot_nodes/visual_shader/vsn_clamp.gd",
	"res://addons/godot_nodes/visual_shader/vsn_const.gd",
	"res://addons/godot_nodes/visual_shader/vsn_curve.gd",
	"res://addons/godot_nodes/visual_shader/vsn_cylinders.gd",
	"res://addons/godot_nodes/visual_shader/vsn_displace.gd",
	"res://addons/godot_nodes/visual_shader/vsn_exponent.gd",
	"res://addons/godot_nodes/visual_shader/vsn_invert.gd",
	"res://addons/godot_nodes/visual_shader/vsn_max.gd",
	"res://addons/godot_nodes/visual_shader/vsn_min.gd",
	"res://addons/godot_nodes/visual_shader/vsn_multiply.gd",
	"res://addons/godot_nodes/visual_shader/vsn_perlin.gd",
	"res://addons/godot_nodes/visual_shader/vsn_power.gd",
	"res://addons/godot_nodes/visual_shader/vsn_ridged_multi.gd",
	"res://addons/godot_nodes/visual_shader/vsn_rotate_point.gd",
	"res://addons/godot_nodes/visual_shader/vsn_scale_bias.gd",
	"res://addons/godot_nodes/visual_shader/vsn_scale_point.gd",
	"res://addons/godot_nodes/visual_shader/vsn_seeded_position.gd",
	"res://addons/godot_nodes/visual_shader/vsn_select.gd",
	"res://addons/godot_nodes/visual_shader/vsn_simplex.gd",
	"res://addons/godot_nodes/visual_shader/vsn_spheres.gd",
	"res://addons/godot_nodes/visual_shader/vsn_terrace.gd",
	"res://addons/godot_nodes/visual_shader/vsn_time_offset.gd",
	"res://addons/godot_nodes/visual_shader/vsn_translate_point.gd",
	"res://addons/godot_nodes/visual_shader/vsn_turbulence.gd",
	"res://addons/godot_nodes/visual_shader/vsn_voronoi.gd",
	"res://addons/godot_nodes/visual_shader/vsn_world_position.gd",
]

## One entry per node type: {script_path, name, category, description},
## read directly off a throwaway instance so the node file itself stays the
## single source of truth for its display name/category/description.
static func get_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for path in NODE_SCRIPT_PATHS:
		var script: GDScript = load(path)
		var probe: VisualShaderNodeCustom = script.new()
		entries.append({
			"script_path": path,
			"name": probe._get_name(),
			"category": probe._get_category(),
			"description": probe._get_description(),
		})
	return entries
