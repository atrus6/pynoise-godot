class_name NoiseComputeGenerator
extends RefCounted
## GPU noise generation via RenderingDevice compute shaders.
##
## Mirrors the role of pynoise's gpu.py (which drove kernels.cl through
## PyOpenCL): this dispatches the same gradient-noise math, ported to
## GLSL in generator_compute.glsl / noise_common.gdshaderinc, through
## Godot's RenderingDevice compute pipeline instead. One shader handles
## every generator type pynoise supports, selected by a generator_type
## push-constant field -- see GeneratorType below.

enum GeneratorType {
	PERLIN,
	BILLOW,
	RIDGED_MULTI,
	VORONOI,
	SPHERES,
	CYLINDERS,
	CHECKERBOARD,
	SIMPLEX,
}

const SHADER_PATH := "res://addons/godot_nodes/compute/generator_compute.glsl"

var _rd: RenderingDevice
var _shader: RID
var _pipeline: RID

func _init() -> void:
	_rd = RenderingServer.create_local_rendering_device()
	if _rd == null:
		push_error("NoiseCompute needs a RenderingDevice (Forward+ or Mobile renderer, not Compatibility or --headless). generate() will return null.")
		return

	var shader_file: RDShaderFile = load(SHADER_PATH)
	var spirv: RDShaderSPIRV = shader_file.get_spirv()
	_shader = _rd.shader_create_from_spirv(spirv)
	_pipeline = _rd.compute_pipeline_create(_shader)

## Low-level entry point behind the typed generate_* wrappers below.
## Dispatches `generator_type` over [min_x, max_x] x [min_y, max_y] at
## depth z, returning a single-channel 32-bit float Image (FORMAT_RF),
## values in libnoise's usual roughly [-1, 1] range. Params that don't
## apply to a given generator type are ignored by the shader.
func generate(
	generator_type: GeneratorType,
	width: int,
	height: int,
	min_x: float, max_x: float,
	min_y: float, max_y: float,
	z: float = 0.0,
	frequency: float = 1.0,
	lacunarity: float = 2.0,
	persistence: float = 0.5,
	octaves: int = 6,
	noise_seed: int = 0,
	quality: int = 2,
	exponent: float = 1.0,
	offset: float = 1.0,
	gain: float = 2.0,
	displacement: float = 1.0,
	enable_distance: bool = false
) -> Image:
	if _rd == null:
		return null
	var bounds_bytes := PackedFloat32Array([min_x, max_x, min_y, max_y]).to_byte_array()
	var noise_params0_bytes := PackedFloat32Array([frequency, lacunarity, persistence, z]).to_byte_array()
	var noise_params1_bytes := PackedFloat32Array([exponent, offset, gain, displacement]).to_byte_array()
	var dims_bytes := PackedInt32Array([width, height, octaves, noise_seed]).to_byte_array()
	var misc_bytes := PackedInt32Array([quality, int(generator_type), 1 if enable_distance else 0, 0]).to_byte_array()

	var push_constant := PackedByteArray()
	push_constant.append_array(bounds_bytes)
	push_constant.append_array(noise_params0_bytes)
	push_constant.append_array(noise_params1_bytes)
	push_constant.append_array(dims_bytes)
	push_constant.append_array(misc_bytes)

	var buffer_size := width * height * 4 # 4 bytes per 32-bit float
	var output_buffer := _rd.storage_buffer_create(buffer_size)

	var uniform := RDUniform.new()
	uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
	uniform.binding = 0
	uniform.add_id(output_buffer)
	var uniform_set := _rd.uniform_set_create([uniform], _shader, 0)

	var compute_list := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(compute_list, _pipeline)
	_rd.compute_list_bind_uniform_set(compute_list, uniform_set, 0)
	_rd.compute_list_set_push_constant(compute_list, push_constant, push_constant.size())

	var groups_x := ceili(width / 8.0)
	var groups_y := ceili(height / 8.0)
	_rd.compute_list_dispatch(compute_list, groups_x, groups_y, 1)
	_rd.compute_list_end()

	_rd.submit()
	_rd.sync()

	var result_bytes := _rd.buffer_get_data(output_buffer)

	_rd.free_rid(uniform_set)
	_rd.free_rid(output_buffer)

	return Image.create_from_data(width, height, false, Image.FORMAT_RF, result_bytes)

## Matches pynoise.noisemodule.Perlin.get_values.
func generate_perlin(
	width: int, height: int,
	min_x: float, max_x: float, min_y: float, max_y: float, z: float = 0.0,
	frequency: float = 1.0, lacunarity: float = 2.0, persistence: float = 0.5,
	octaves: int = 6, noise_seed: int = 0, quality: int = 2
) -> Image:
	return generate(GeneratorType.PERLIN, width, height, min_x, max_x, min_y, max_y, z, frequency, lacunarity, persistence, octaves, noise_seed, quality)

## Matches pynoise.noisemodule.Billow.get_values.
func generate_billow(
	width: int, height: int,
	min_x: float, max_x: float, min_y: float, max_y: float, z: float = 0.0,
	frequency: float = 1.0, lacunarity: float = 2.0, persistence: float = 0.5,
	octaves: int = 6, noise_seed: int = 0, quality: int = 2
) -> Image:
	return generate(GeneratorType.BILLOW, width, height, min_x, max_x, min_y, max_y, z, frequency, lacunarity, persistence, octaves, noise_seed, quality)

## Matches pynoise.noisemodule.RidgedMulti.get_values.
func generate_ridged_multi(
	width: int, height: int,
	min_x: float, max_x: float, min_y: float, max_y: float, z: float = 0.0,
	frequency: float = 1.0, lacunarity: float = 2.0,
	octaves: int = 6, noise_seed: int = 0, exponent: float = 1.0, offset: float = 1.0, gain: float = 2.0,
	quality: int = 2
) -> Image:
	return generate(GeneratorType.RIDGED_MULTI, width, height, min_x, max_x, min_y, max_y, z, frequency, lacunarity, 0.5, octaves, noise_seed, quality, exponent, offset, gain)

## Matches pynoise.noisemodule.Voronoi.get_values -- note pynoise's own
## Voronoi.get_values is an unvectorized per-pixel Python loop, so this
## is a genuine speedup on top of being a port.
func generate_voronoi(
	width: int, height: int,
	min_x: float, max_x: float, min_y: float, max_y: float, z: float = 0.0,
	displacement: float = 1.0, enable_distance: bool = false, frequency: float = 1.0, noise_seed: int = 0
) -> Image:
	return generate(GeneratorType.VORONOI, width, height, min_x, max_x, min_y, max_y, z, frequency, 2.0, 0.5, 6, noise_seed, 2, 1.0, 1.0, 2.0, displacement, enable_distance)

## Matches pynoise.noisemodule.Spheres.get_values.
func generate_spheres(
	width: int, height: int,
	min_x: float, max_x: float, min_y: float, max_y: float, z: float = 0.0,
	frequency: float = 1.0
) -> Image:
	return generate(GeneratorType.SPHERES, width, height, min_x, max_x, min_y, max_y, z, frequency)

## Matches pynoise.noisemodule.Cylinders.get_values.
func generate_cylinders(
	width: int, height: int,
	min_x: float, max_x: float, min_y: float, max_y: float, z: float = 0.0,
	frequency: float = 1.0
) -> Image:
	return generate(GeneratorType.CYLINDERS, width, height, min_x, max_x, min_y, max_y, z, frequency)

## Matches pynoise.noisemodule.Checkerboard.get_values (note: pynoise's
## Checkerboard.get_value doesn't apply frequency, and neither does
## this -- see noise_checkerboard in noise_common.gdshaderinc).
func generate_checkerboard(
	width: int, height: int,
	min_x: float, max_x: float, min_y: float, max_y: float, z: float = 0.0
) -> Image:
	return generate(GeneratorType.CHECKERBOARD, width, height, min_x, max_x, min_y, max_y, z)

## Approximates pynoise.noisemodule.Simplex.get_value; pynoise itself
## has no get_values() override for Simplex (batch/GPU generation isn't
## supported at all in the original). See the fidelity caveat at the
## top of noise_common.gdshaderinc -- the permutation table here is
## fixed, not derived from numpy per seed.
func generate_simplex(
	width: int, height: int,
	min_x: float, max_x: float, min_y: float, max_y: float, z: float = 0.0,
	frequency: float = 1.0, persistence: float = 0.5, lacunarity: float = 2.0,
	octaves: int = 6, noise_seed: int = 0
) -> Image:
	return generate(GeneratorType.SIMPLEX, width, height, min_x, max_x, min_y, max_y, z, frequency, lacunarity, persistence, octaves, noise_seed)

## True if compute shaders are available (Forward+ or Mobile renderer).
func is_supported() -> bool:
	return _rd != null


func cleanup() -> void:
	if _rd == null:
		return
	if _pipeline.is_valid():
		_rd.free_rid(_pipeline)
	if _shader.is_valid():
		_rd.free_rid(_shader)
	if _rd:
		_rd.free()
