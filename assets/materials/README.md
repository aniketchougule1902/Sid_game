# The Meridian workshop: original surface library

These textures were designed for the native Memory Maze chamber. There are no scanned, downloaded, marketplace or AI-image-service assets in this set. Each 512×512 repeat is synthesized independently from deterministic periodic fields, using layered physical surface features instead of painting highlights or photographing a lit surface.

| Runtime stem | What it depicts |
| --- | --- |
| `stone` | Cut limestone in alternating courses. Sunken grout, chipped bevels, local mineral beds and hairline cracks. |
| `moss` | Fissured dark rock with olive moss fibers and desaturated patches of lichen. |
| `metal` | Lathe-marked brass casting: exposed brown-gold brass gives way to green corrosion and small casting pits. |
| `wood` | Quarter-cut oak with interrupted growth lines, longitudinal fibers, pin knots and pores. |
| `cloth` | Dyed expedition cloth: alternating over/under warp and weft with spun fiber relief. |
| `crystal` | Translucent-looking smoked teal mineral, lobed cleavage bands and pale inclusions; real-time lighting supplies the reflection highlights. |

Each stem has an `_albedo.png` (sRGB color, RGB8), `_normal.png` (linear tangent normal, OpenGL +Y convention, RGB8) and `_roughness.png` (linear roughness, mono8; white = rough). Use repeat sampling and mipmaps. There are no baked shadows, point lights or environment reflections in these maps. In particular the albedo is not an image of a final game screen. The native renderer determines which maps are sampled by each material and quality tier.

**Authoring:** Python 3, NumPy, SciPy and Pillow; run `python assets/materials/bake.py` from the project root. The seed is fixed in the source. This script is not required on a phone. Run `python assets/materials/validate.py` to check all PNG signatures, dimensions, seam discontinuities, normal vectors and the original portal's GLB geometry.
