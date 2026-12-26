# Cinematic art: The Sunken Observatory

Both portrait backgrounds are original in-engine-independent cinematics made for Memory Maze. The stone courses, carved archivolts, stepped courtyard, lotus astrolabe, plants, traveler, clothing and lantern are generated from geometry. Materials are procedural. No stock imagery, textures or character meshes are used in these frames.

This directory is development source and is not part of the Flutter runtime asset bundle. The title and lobby use the finished PNGs under `assets/art`. The maze itself is rendered separately in real time and does not use these images as gameplay screenshots.

## Rebuild from the Flutter project folder

Blender 4.3+, Python 3, Pillow, SciPy and NumPy:

```sh
blender -b -t 3 -P art_source/render_temple.py -- intro /tmp/mm-intro-raw.png
blender -b -t 3 -P art_source/render_temple.py -- lobby /tmp/mm-lobby-raw.png
python3 art_source/finish_art.py /tmp/mm-intro-raw.png assets/art/intro.png
python3 art_source/finish_art.py /tmp/mm-lobby-raw.png assets/art/lobby.png
```

Append `draft` to a Blender command to produce a small framing proof. Finished artwork is composed for portrait cover cropping, with live Flutter elements laid over it.
