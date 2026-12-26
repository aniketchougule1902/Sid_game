# Art sources for The Lost Gate

The horizontal 2.1 menus use the newly generated clean cinematic plates and reward artwork listed in cinematic-art.md. Previous portrait menu illustrations are no longer packaged. The Blender primitive helpers in render_temple.py are retained because the original character exporter uses them; the earlier portrait artwork pipeline is not part of the game.

## Playable explorer rig

Ori is a project-original expedition explorer authored in `ori_character.py`. The adult-scale character features a shaped face and hair, a raised double-lined storm hood, a stitched rain mantle, a weathered leather jerkin, a compressed canvas backpack with bedroll, a map satchel, lace-up boots and a caged lantern. The model contains approximately 76,000 triangles, 11 articulated mesh batches, and 17 materials. No external characters, geometry, or scans are used.

`export_explorer.py` borrows the project's Blender primitive helpers, assembles Ori, and exports native-loader-compatible glTF: Y-up, +Z forward, indexed triangles, UVs, normals, original per-vertex color and material factors. Cloth and metal use the renderer's material descriptors, the leather descriptor uses original procedural hide grain, and other surfaces retain their own authored colors. Independent limb pivots drive looping `Idle` and `Walk` clips without requiring skinned mesh support.

```sh
blender -b -t 1 -P art_source/export_explorer.py -- assets/models/Realistic-Explorer.glb
python3 art_source/verify_explorer.py assets/models/Realistic-Explorer.glb
```

An optional second argument to the verifier creates a front, back and mid-stride contact sheet. The original Ori rig is preserved separately.
