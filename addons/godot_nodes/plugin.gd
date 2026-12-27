@tool
extends EditorPlugin
## Intentionally inert: VisualShaderNodeCustom subclasses (e.g.
## VisualShaderNodePyNoisePerlin) register themselves automatically through
## Godot's global class_name scan as soon as they exist in the project with
## a class_name -- this plugin doesn't need to add_custom_type() them, or
## do anything else, for the addon to work. It exists purely so the addon
## is installable (plugin.cfg needs a matching script).
##
## The runnable graph editor (demo/noise_graph_demo.tscn, built on
## addons/godot_nodes/editor_ui/) is a normal scene, not an editor
## integration -- run the project to use it, no plugin/menu involvement.
