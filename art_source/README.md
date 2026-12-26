# Cinematic art: The Sunken Observatory

Both portrait backgrounds are original in-engine-independent cinematics made for Memory Maze. The stone courses, carved archivolts, stepped courtyard, lotus astrolabe, plants, traveler, clothing and lantern are generated from geometry. Materials are procedural. No stock imagery, textures or character meshes are used in these frames.

This directory is development source and is not part of the Flutter runtime asset bundle. The title uses the intro PNG; the lobby image appears during warmup, dissolves to the live lobby scene, and also backs the expedition journal. The maze itself is rendered separately in real time and does not use these images as gameplay screenshots.

## Rebuild from the Flutter project folder

Blender 4.3+, Python 3, Pillow, SciPy and NumPy:

```sh
blender -b -t 3 -P art_source/render_temple.py -- intro /tmp/mm-intro-raw.png
blender -b -t 3 -P art_source/render_temple.py -- lobby /tmp/mm-lobby-raw.png
python3 art_source/finish_art.py /tmp/mm-intro-raw.png assets/art/intro.png
python3 art_source/finish_art.py /tmp/mm-lobby-raw.png assets/art/lobby.png
```

Append `draft` to a Blender command to produce a small framing proof. Finished artwork is composed for portrait cover cropping, with live Flutter elements laid over it.

## Playable explorer rig

Ori is a project-original unhooded explorer authored in `ori_character.py`. The 1.683 m character features a shaped face and hair, a lowered hood, a stitched rain mantle, a weathered leather jerkin, a map satchel, lace-up boots and a caged lantern. The model contains 51,918 triangles, 11 articulated mesh batches, and 17 materials. No external characters, geometry, or scans are used.

`export_explorer.py` borrows the project's Blender primitive helpers, assembles Ori, and exports native-loader-compatible glTF: Y-up, +Z forward, indexed triangles, UVs, normals, original per-vertex color and material factors. Cloth and metal use the renderer's material descriptors; other surfaces retain their own authored colors. Independent limb pivots drive looping `Idle` and `Walk` clips without requiring skinned mesh support.

```sh
blender -b -t 1 -P art_source/export_explorer.py -- assets/models/Realistic-Explorer.glb
python3 art_source/verify_explorer.py assets/models/Realistic-Explorer.glb
```

An optional second argument to the verifier creates a front, back and mid-stride contact sheet. The original Ori rig is preserved separately.
