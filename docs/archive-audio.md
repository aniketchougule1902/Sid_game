# The Seventh Ferry: interactive original score

The archival signal is a sparse five-attack bronze gesture. Sample-free acoustic synthesis gives a single family of sounds to an otherwise changing world: beating brass and glass modes, bowed resonators, air moving over stone, low skin pulses and a chamber response. The chapter-end imprint stays small. Only after the seventh ferry is safe does the full flood-warning bell sound, with its beating prime, tierce and quint dissolving into falling water.

| Cue | Score time | Placement |
|---|---:|---|
| Below the Waterline | 0:20.0 | Opening sequence |
| The Moth in the Archive | 0:43.2 | Expedition lobby, chapter selection, settings; loop |
| Read the Water | 0:18.48 | Memorization; loop |
| Weight of a Footfall | 0:37.92 | Exploration; loop. Pause ducks it in place. |
| A Mark in Bronze | 0:08.4 | Ordinary chamber win, once |
| The Water Remembers | 0:07.4 | Lost expedition, once |
| The Seventh Ferry | 0:14.2 | Final chamber; first full warning-bell toll |

Six additional short, independently mixed effects: tap, boot on grit, gate crossing, broken recall, checkpoint imprint and map reveal. The Android mixer streams only active score tracks, crossfades over 720 ms and plays short, preloaded effects in a seven-voice SoundPool. It pauses on background/audio-focus loss and ducks under interruptions. Music and effects are separately adjustable; no network, microphone or storage permission required. Ogg Vorbis, 32 kHz stereo; no downloaded music, recordings or soundfonts.

**Rebuild:** `python tools/audio/render_archive.py` (Python, NumPy, SciPy and FFmpeg/libvorbis at build-tool time only).
**Audit:** `python tools/audio/verify_archive.py` fully decodes the assets, checking inventory, rate, channels, durations, waveform headroom, energy and loop-seam discontinuity.
