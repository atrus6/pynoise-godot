extends Control
## Runnable noise graph editor: drag out VisualShaderNodePyNoise* nodes
## (addons/godot_nodes/visual_shader/), wire them together, and see the
## result live on a plane/sphere/cylinder, with buttons to export the
## composed graph as PNG textures -- a flat square, plus UV-correct wraps
## for a sphere and a cylinder.
##
## This scene is purely a consumer of addons/godot_nodes/editor_ui/
## NoiseGraphEditor (the left-hand graph widget) -- it owns the 3D preview
## meshes, the bake capture viewports, and the PNG export flow, and just
## applies whatever ShaderMaterials the graph editor emits.
##
## The sphere/cylinder bakes reuse the exact same flat-quad-plus-
## orthographic-camera setup as the square bake (no real curved geometry,
## no camera trickery) -- what makes them "wrap correctly" is that their
## mesh isn't a flat PlaneMesh: it's built here via SurfaceTool with each
## vertex's TRUE sphere/cylinder surface position stashed in the CUSTOM0
## vertex channel (a raw per-vertex data channel Godot never transforms),
## which NoiseGraphEditor's _populate_graph substitutes into the graph (via
## a VisualShaderNodeVaryingGetter -- see its substitute_position_source
## parameter) instead of the graph's real position source when building
## those two materials. Because the noise is evaluated per-fragment from
## that genuine 3D surface position, the result is continuous/seamless by
## construction -- no explicit seam-blending needed.
##
## The bake viewports are NOT wrapped in a SubViewportContainer -- that
## control resizes its child SubViewport to match its own on-screen box
## when stretch=true, which silently overrode the resolution set here and
## (since three side-by-side boxes in a 420px-wide panel don't divide
## evenly) made it slightly non-square, causing visible black bars where
## the orthographic camera's frustum no longer matched the bake mesh. The
## bake viewports render at a fixed resolution/aspect ratio of their own,
## parented under the non-visual BakeViewports node; each shape's on-screen
## thumbnail is a plain TextureRect bound to that viewport's texture, which
## can scale the preview down independently of the actual capture
## resolution.

const NoiseGraphEditor = preload("res://addons/godot_nodes/editor_ui/noise_graph_editor.gd")

## Vertex grid resolution for the sphere/cylinder bake meshes. Noise is
## sampled per-fragment (not per-vertex), but the SURFACE POSITION fed into
## it is linearly interpolated across each triangle from this grid, so too
## coarse a grid facets a curved surface visibly.
const SURFACE_MESH_RESOLUTION := 96

## The sphere bake uses a 2:1 (width:height) viewport/mesh to match the
## standard equirectangular convention (u spans the full 360° longitude,
## v only 180° latitude -- a square texture would squash the horizontal
## axis by 2x relative to the vertical). The camera's `size` (see .tscn)
## is the VERTICAL extent regardless of aspect (Camera3D's default
## keep_aspect is KEEP_HEIGHT), so the mesh's own horizontal extent must
## be widened to match, or the frustum and the mesh disagree and you get
## exactly the black-bar bug described above, just self-inflicted instead
## of from the SubViewportContainer.
const SPHERE_MESH_WIDTH_SCALE := 4.0
const DEFAULT_MESH_WIDTH_SCALE := 2.0

@onready var _graph_editor: NoiseGraphEditor = %GraphEditorPanel
@onready var _preview_plane: MeshInstance3D = %PreviewPlane
@onready var _preview_sphere: MeshInstance3D = %PreviewSphere
@onready var _preview_cylinder: MeshInstance3D = %PreviewCylinder

@onready var _bake_square_plane: MeshInstance3D = %BakeSquarePlane
@onready var _bake_sphere_plane: MeshInstance3D = %BakeSpherePlane
@onready var _bake_cylinder_plane: MeshInstance3D = %BakeCylinderPlane

@onready var _bake_square_viewport: SubViewport = %BakeSquareViewport
@onready var _bake_sphere_viewport: SubViewport = %BakeSphereViewport
@onready var _bake_cylinder_viewport: SubViewport = %BakeCylinderViewport

@onready var _square_thumbnail: TextureRect = %SquareThumbnail
@onready var _sphere_thumbnail: TextureRect = %SphereThumbnail
@onready var _cylinder_thumbnail: TextureRect = %CylinderThumbnail

@onready var _export_square_button: Button = %ExportSquareButton
@onready var _export_sphere_button: Button = %ExportSphereButton
@onready var _export_cylinder_button: Button = %ExportCylinderButton
@onready var _export_dialog: FileDialog = %ExportFileDialog

var _pending_export_viewport: SubViewport = null

func _ready() -> void:
	_bake_sphere_plane.mesh = _build_uv_surface_mesh(_sphere_surface_position, SPHERE_MESH_WIDTH_SCALE)
	_bake_cylinder_plane.mesh = _build_uv_surface_mesh(_cylinder_surface_position, DEFAULT_MESH_WIDTH_SCALE)

	_square_thumbnail.texture = _bake_square_viewport.get_texture()
	_sphere_thumbnail.texture = _bake_sphere_viewport.get_texture()
	_cylinder_thumbnail.texture = _bake_cylinder_viewport.get_texture()

	_graph_editor.shader_rebuilt.connect(_on_shader_rebuilt)
	_export_square_button.pressed.connect(_on_export_pressed.bind(_bake_square_viewport, "noise_square.png"))
	_export_sphere_button.pressed.connect(_on_export_pressed.bind(_bake_sphere_viewport, "noise_sphere.png"))
	_export_cylinder_button.pressed.connect(_on_export_pressed.bind(_bake_cylinder_viewport, "noise_cylinder.png"))
	_export_dialog.file_selected.connect(_on_export_path_selected)
	_load_example_graph()


## Starts with a small graph so there's something to look at:
## position -> turbulence -> ridged multifractal, blended with Perlin noise.
func _load_example_graph() -> void:
	const VSN := "res://addons/godot_nodes/visual_shader/"
	_graph_editor.clear_graph()
	var pos := _graph_editor.add_noise_node(VSN + "vsn_world_position.gd", Vector2(20, 230))
	var turb := _graph_editor.add_noise_node(VSN + "vsn_turbulence.gd", Vector2(240, 30))
	var ridged := _graph_editor.add_noise_node(VSN + "vsn_ridged_multi.gd", Vector2(520, 0))
	var perlin := _graph_editor.add_noise_node(VSN + "vsn_perlin.gd", Vector2(520, 520))
	var blend := _graph_editor.add_noise_node(VSN + "vsn_blend.gd", Vector2(820, 300))
	var out := _graph_editor.add_output(Vector2(1040, 340))
	_graph_editor.connect_ports(pos, 0, turb, 0)
	_graph_editor.connect_ports(turb, 0, ridged, 0)
	_graph_editor.connect_ports(pos, 0, perlin, 0)
	_graph_editor.connect_ports(ridged, 0, blend, 0)
	_graph_editor.connect_ports(perlin, 0, blend, 1)
	_graph_editor.connect_ports(perlin, 0, blend, 2)
	_graph_editor.connect_ports(blend, 0, out, 0)
	var graph := _graph_editor.find_child("GraphEdit", true, false) as GraphEdit
	if graph:
		graph.zoom = 0.6

func _on_shader_rebuilt(preview_material: ShaderMaterial, bake_materials: Dictionary) -> void:
	_preview_plane.material_override = preview_material
	_preview_sphere.material_override = preview_material
	_preview_cylinder.material_override = preview_material

	_bake_square_plane.material_override = bake_materials[NoiseGraphEditor.BAKE_SHAPE_SQUARE]
	_bake_sphere_plane.material_override = bake_materials[NoiseGraphEditor.BAKE_SHAPE_SPHERE]
	_bake_cylinder_plane.material_override = bake_materials[NoiseGraphEditor.BAKE_SHAPE_CYLINDER]

func _on_export_pressed(viewport: SubViewport, default_filename: String) -> void:
	_pending_export_viewport = viewport
	_export_dialog.current_file = default_filename
	_export_dialog.popup_centered_ratio(0.7)

func _on_export_path_selected(path: String) -> void:
	if _pending_export_viewport == null:
		return
	var viewport := _pending_export_viewport
	_pending_export_viewport = null
	# The bake viewport renders continuously while visible, but wait a
	# couple of frames to be sure the most recent rebuild has actually
	# reached the framebuffer before reading it back.
	await get_tree().process_frame
	await get_tree().process_frame
	var img := viewport.get_texture().get_image()
	var err := img.save_png(path)
	if err != OK:
		push_error("PyNoise: failed to export PNG to %s (%s)" % [path, error_string(err)])

## Builds a flat x/z quad (Z always [-1, 1], X spanning
## [-width_scale/2, width_scale/2]) whose CUSTOM0 vertex channel carries
## `surface_position_fn`'s true 3D surface position instead of the quad's
## own flat geometry -- see class doc comment. `width_scale` must match the
## target viewport's aspect ratio (width/height), or the orthographic
## camera's frustum (fixed vertical size, horizontal = size * aspect) won't
## line up with the mesh and part of the frame renders as black background.
func _build_uv_surface_mesh(surface_position_fn: Callable, width_scale: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGB_FLOAT)

	var res := SURFACE_MESH_RESOLUTION
	for row in res + 1:
		for col in res + 1:
			var u := float(col) / res
			var v := float(row) / res
			var surface_pos: Vector3 = surface_position_fn.call(u, v)
			st.set_custom(0, Color(surface_pos.x, surface_pos.y, surface_pos.z, 0.0))
			st.add_vertex(Vector3((u - 0.5) * width_scale, 0.0, v * 2.0 - 1.0))

	for row in res:
		for col in res:
			var i0 := row * (res + 1) + col
			var i1 := i0 + 1
			var i2 := i0 + (res + 1)
			var i3 := i2 + 1
			# Winding chosen (empirically, via a real-rendering test -- a
			# hand-derived guess had this backwards) so the flat quad's
			# geometric normal faces +Y, matching the bake camera looking
			# straight down.
			st.add_index(i0)
			st.add_index(i1)
			st.add_index(i2)
			st.add_index(i1)
			st.add_index(i3)
			st.add_index(i2)

	return st.commit()

## Standard equirectangular sphere parameterization (u = longitude, v =
## latitude from pole to pole). Noise has no inherent orientation, so exact
## axis/rotation agreement with Godot's own SphereMesh UVs doesn't matter
## for how it looks -- what matters is that it's a genuine, continuous
## sphere-surface sampling (automatically seamless at u=0/u=1 and both
## poles) using any standard equirectangular convention.
static func _sphere_surface_position(u: float, v: float) -> Vector3:
	var theta := u * TAU
	var phi := v * PI
	return Vector3(sin(phi) * cos(theta), cos(phi), sin(phi) * sin(theta))

## Standard cylindrical side-surface parameterization (u = angle around,
## v = height); doesn't include the cap disks, matching this addon's flat
## bake conventions elsewhere and covering the dominant, most useful part
## of a cylinder texture.
static func _cylinder_surface_position(u: float, v: float) -> Vector3:
	var theta := u * TAU
	var y := (v - 0.5) * 2.0
	return Vector3(cos(theta), y, sin(theta))
