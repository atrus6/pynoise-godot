# Store listing: PyNoise for Godot

Draft for the Godot Asset Store (store.godotengine.org). Copy each field into
the asset's Settings, Media and Versions tabs.

## Settings

**Asset name:** PyNoise for Godot

**Publisher:** Bearsif Industries

**Summary:** Libnoise-style coherent noise as VisualShader nodes and GPU compute generators, plus a runtime node-graph editor.

**Description:**

Coherent noise in the style of libnoise, as Godot VisualShader nodes and GPU
compute generators. Build terrain heightmaps, planet textures, marble, wood,
clouds or lava by wiring generators, transforms and combiners together, all
running on the GPU.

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

Install by copying `addons/godot_nodes` into your project's `addons` folder. Full documentation, a demo project and tests are in the source repository.

**Dependencies:** The GPU compute generators need the Forward+ or Mobile renderer.

**Asset type:** Addon

**Category:** Shaders (pick the closest available)

**Tags:** noise, visual-shader, compute, terrain

**License:** MIT

**Source code link:** (the repository URL once it's published)

**AI usage disclosure:** Yes. Parts of this addon's code and documentation were written with AI assistance and then reviewed and tested. (The store makes this field mandatory when AI was used; adjust the wording if you prefer.)

## Media

**Thumbnail (16:9):** `media/thumbnail.png`

**Screenshots:** `media/screenshot_demo.png`

## Version 1.0.0

**Files:** the ZIP from `git archive` (see `RELEASING.md` in the parent folder); it contains only `addons/godot_nodes`.

**Minimum Godot version:** 4.7 (developed and tested on 4.7.2)

**Changelog:** see `CHANGELOG.md`.
