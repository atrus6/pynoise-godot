# PyNoise for Godot

Coherent noise in the style of libnoise, as Godot VisualShader nodes and GPU
compute generators. Build terrain heightmaps, planet textures, marble, wood,
clouds or lava by wiring generators, transforms and combiners together, all
running on the GPU.

![Screenshot](media/screenshot_demo.png)

It's a port of [pynoise](https://pypi.org/project/pynoise/), the Python port of
libnoise, and is checked against pynoise's output.

Three ways to use it, all sharing the same noise math:

1. **VisualShader nodes**: 31 nodes that appear in Godot's VisualShader editor
   under *PyNoise*, *PyNoise/Transform* and *PyNoise/Combine*. Use them in any
   material.
2. **Compute generators**: `NoiseComputeGenerator` bakes generator noise
   straight to an `Image` on the GPU, for heightmaps and textures.
3. **Runtime graph editor**: `NoiseGraphEditor`, a `GraphEdit` widget your
   players or tools can use to wire noise graphs inside a running game, with
   live previews.

## Nodes

- **Generators**: Perlin, Billow, Ridged Multifractal, Voronoi, Simplex,
  Spheres, Cylinders, Checkerboard, Const, World Position, Seeded Position.
- **Transforms**: Scale Point, Translate Point, Rotate Point, Turbulence,
  Displace, Time Offset.
- **Combiners and modifiers**: Add, Multiply, Min, Max, Power, Blend, Select,
  Abs, Clamp, Invert, Exponent, Scale/Bias, Curve, Terrace.

Most numeric settings (frequency, octaves, seed...) are input ports: edit them
on the node, or wire another node in to drive them.

## Install

Copy `addons/godot_nodes` into your project's `addons` folder. The nodes show
up in the VisualShader editor's node list straight away.

## Quick start: bake a heightmap

```gdscript
var gen := NoiseComputeGenerator.new()
if gen.is_supported():
	var img := gen.generate_perlin(512, 512, 0.0, 4.0, 0.0, 4.0)   # size, x range, y range
	# Values are roughly -1..1 in a single float channel (FORMAT_RF).
	$Terrain.heightmap = img
gen.cleanup()
```

The compute generators need the **Forward+** or **Mobile** renderer. They're not
available with Compatibility or `--headless`; `is_supported()` tells you.

## Runtime graph editor

`NoiseGraphEditor` is a `Control`. Add it to a UI scene to give users a node
editor; it rebuilds a real `VisualShader` on every change. See
`demo/noise_graph_demo.tscn` in the repository for a complete editor with
plane, sphere and cylinder previews and seamless PNG export.

## Demo

Open the project and press Play: a full noise-graph editor with live plane, sphere and cylinder previews and PNG export.

## Tests

```bash
godot4 --headless --path . res://tests/test_all_nodes.tscn
godot4 --headless --path . res://tests/test_graph_editor.tscn
godot4 --path . res://tests/test_all_generators.tscn   # GPU compute, needs a display
```

## License

MIT, see [LICENSE](LICENSE). Made by Bearsif Industries.
