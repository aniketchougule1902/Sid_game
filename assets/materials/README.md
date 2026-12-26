# Meridian surface workshop v2

Six original **1024 × 1024 PBR tile sets** authored from deterministic, periodic surface/height fields. These are fresh 1K bakes with new geometric fields and surface details, not enlarged old images. No scans, stock assets, photographs or image generators are involved.

| Set | Authored surface signals |
| --- | --- |
| stone | Four variable-length limestone courses, eroded and chipped joints, localized water film, calcite aggregate, pores, shell fragments, tool marks, and weathered algae in mortar. |
| moss | Faulted slate with irregular rock faces, moss cushions, individual fronds and pale lichen islands. |
| metal | Cast bronze with irregular verdigris, casting porosity, fine lathe grooves and a field of individual tapered hairline scratches. |
| wood | Quarter-sawn wet oak with distorted grain around knots, medullary rays, open vessels and longitudinal splits. |
| cloth | Alternating warp/weft relief, twisted fibers, lint and unevenly worn teal-dyed fabric. |
| crystal | Smoky teal silicate with mineral inclusions, fine cleavage planes and variable surface polish. |

**Channels:** albedo is color RGB8; tangent normal is linear RGB8 (+Y/OpenGL); roughness is linear gray8, white rough. Height, color and roughness reference the same surface structures. Lighting and reflections are calculated in the renderer, not painted into base color. Use repeat and mipmap sampling. A 1024 six-layer RGBA albedo/normal array plus R8 roughness array is approximately 72 MiB including mipmaps; a renderer using RGBA8 for all three requires 96 MiB. Choose a lower upload size on constrained GPUs.

From project root run `python assets/materials/bake.py` (Python 3, NumPy, SciPy, Pillow); pass material names to regenerate a subset. Run `python assets/materials/validate.py` for PNG, seam, normal-vector and existing portal geometry checks. No authoring tools are required on the device.
