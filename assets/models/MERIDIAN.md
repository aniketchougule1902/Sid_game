# Meridian portal

`Astral-Gate.glb` is an original, editable glTF 2.0 structure created specifically for the native game. It is a mesh, not a billboard. The front is +Z, Y is up, and the origin is on the floor in the center of the opening. The gap is at least 2.30 m wide through a height of 3.70 m; the arch rises farther inside the semicircle.

Thirty-two named architectural groups describe the two patinated plinths, dressed stone courses, fluted jambs, collars, capital moldings, 15 radial voussoirs, inset brass lips, sky bearings, the central astrolabe and its cut crystal. Both sides and the soffit have geometry so the camera can pass through. The indexed triangles have explicit vertex normals and repeatable planar texture coordinates. Six named standard metallic/roughness materials supply self-contained fallback colors for viewing in Blender or another glTF tool. The name prefixes `stone-`, `metal-` and `crystal-` identify the native surface families.

To recreate the model without external assets: `python assets/models/build_gate.py` (Python 3 + NumPy). The end result has 10,624 triangles. The game loads the binary asset, not the generator.
