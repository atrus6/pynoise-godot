extends Node

const NoiseComputeGenerator = preload("res://addons/godot_nodes/compute/noise_compute.gd")

func _ready() -> void:
	var gen := NoiseComputeGenerator.new()
	if not gen.is_supported():
		print("SKIPPED: compute shaders need a GPU renderer (run without --headless)")
		get_tree().quit()
		return
	var size := 6

	print("== perlin ==")
	_dump(gen.generate_perlin(size, size, 0.0, 3.0, 0.0, 3.0, 0.25, 1.0, 2.0, 0.5, 6, 0, 2))

	print("== billow ==")
	_dump(gen.generate_billow(size, size, 0.0, 3.0, 0.0, 3.0, 0.25, 1.0, 2.0, 0.5, 6, 0, 2))

	print("== ridged_multi ==")
	_dump(gen.generate_ridged_multi(size, size, 0.0, 3.0, 0.0, 3.0, 0.25, 1.0, 2.0, 6, 0, 1.0, 1.0, 2.0, 2))

	print("== voronoi (enable_distance=false) ==")
	_dump(gen.generate_voronoi(size, size, 0.0, 3.0, 0.0, 3.0, 0.25, 1.0, false, 1.0, 0))

	print("== voronoi (enable_distance=true) ==")
	_dump(gen.generate_voronoi(size, size, 0.0, 3.0, 0.0, 3.0, 0.25, 1.0, true, 1.0, 0))

	print("== spheres ==")
	_dump(gen.generate_spheres(size, size, 0.0, 3.0, 0.0, 3.0, 0.25, 1.0))

	print("== cylinders ==")
	_dump(gen.generate_cylinders(size, size, 0.0, 3.0, 0.0, 3.0, 0.25, 1.0))

	print("== checkerboard ==")
	_dump(gen.generate_checkerboard(size, size, 0.0, 3.0, 0.0, 3.0, 0.25))

	print("== simplex (no CPU cross-check, informational only) ==")
	_dump(gen.generate_simplex(size, size, 0.0, 3.0, 0.0, 3.0, 0.25, 1.0, 0.5, 2.0, 6, 0))

	gen.cleanup()
	print("done")
	get_tree().quit()

func _dump(image: Image) -> void:
	for y in image.get_height():
		var row := []
		for x in image.get_width():
			row.append(snappedf(image.get_pixel(x, y).r, 0.0001))
		print(row)
