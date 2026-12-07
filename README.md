# Piano Visualizer

A Godot 4.7 falling-notes piano visualizer with MIDI parsing, synchronized audio playback, an 88-key keyboard layout, custom shaders, GPU hit particles, and Godot Movie Maker video export.

## Requirements

- [Godot Engine 4.7+](https://godotengine.org/download/) (Standard / GDScript)
- [Git LFS](https://git-lfs.com/) (for audio and image assets)
- `ffmpeg` (optional, for converting Movie Maker frames/AVI to MP4/MOV)
- `gdtoolkit` (optional, for linting/formatting: `pip install gdtoolkit`)

## Quick Start

1. Clone with Git LFS assets:
   ```bash
   git clone https://github.com/melledijkstra/piano_visualizer.git
   cd piano_visualizer
   git lfs pull
   ```
2. Open `project.godot` in Godot 4.7+ and run the main scene (`render.tscn`).
3. To pick a MIDI file via file dialog, run `settings.tscn`.

### Automated Linux / Cloud Environment Setup

On Ubuntu/Debian (or automatically in Antigravity via `.agents/environment.json`), run:

```bash
bash scripts/setup-env.sh
```

This idempotently installs Godot `4.7.2`, `gdtoolkit` (`gdlint`/`gdformat`), `git-lfs`, `ffmpeg`, `xvfb`, and Mesa Vulkan drivers (Lavapipe), pulls Git LFS assets, and imports the Godot project.

## Architecture

| Component | Responsibility |
| :--- | :--- |
| `midi_preprocessor.gd` | Flattens multi-track MIDI events into chronological `NoteData` entries with tempo handling |
| `song_data.gd` / `note_data.gd` | Domain models for parsed songs, pitches, durations, and key names |
| `midi_sequencer.gd` | Playback clock (`current_time`, play/pause, scrubbing); emits `song_loaded` and `time_updated` |
| `note_field.gd` | Spawns, positions, and cleans up falling `NoteNode` instances aligned to the keyboard |
| `components/keyboard.gd` | Renders the 88-key piano (A0–C8) and exposes key X-positions and widths |
| `particle_manager.gd` | Spawns GPU particle bursts when notes hit the keyboard |
| `audio_player.gd` | Syncs audio playback with `MIDISequencer` |
| `hud.gd` | Displays speed, time, note counter, and playback controls (auto-hidden in Movie Maker mode) |

## Testing & Linting

Run headless tests (exits `0` on pass, `1` on failure):

```bash
godot --headless res://tests/test_runner.tscn
```

Format and lint GDScript files:

```bash
gdformat *.gd components/*.gd globals/*.gd tests/*.gd _debug/*.gd
gdlint .
```

## Recording with Godot Movie Maker

1. Configure `movie_writer/movie_file` in [Project Settings](./project.godot) (defaults to `res://output/output.avi`; use `res://output/output.png` for lossless PNG frame captures).
2. Run Godot with Movie Maker enabled (`--write-movie output/output.avi` or via the editor Movie Maker button). Nodes in the `hidden_from_movie` group (`HUD`, `DebugMenu`) are automatically removed.
   - On headless Linux/cloud VMs (no physical display), wrap Godot with `xvfb-run`:
     ```bash
     xvfb-run -a -s "-screen 0 1920x1080x24" godot --write-movie output/output.avi --fixed-fps 30 --quit-after 450
     ```
3. Convert with `ffmpeg`:
   - PNG frames to high-quality `.mp4`:
     ```bash
     ffmpeg -framerate 60 -i output/output%08d.png -c:v libx264 -preset veryslow -crf 15 -pix_fmt yuv420p output/output.mp4
     ```
   - PNG frames to ProRes `.mov`:
     ```bash
     ffmpeg -framerate 60 -i output/output%08d.png -c:v prores_ks -profile:v 3 -vendor apl0 -pix_fmt yuv422p10le output/output.mov
     ```
   - `.avi` to `.mp4` (stream copy):
     ```bash
     ffmpeg -i output/output.avi -c:v copy -c:a copy output/output.mp4
     ```
   - `.avi` to WhatsApp-compatible `.mp4`:
     ```bash
     ffmpeg -i output/output.avi -c:v libx264 -profile:v main -level 3.1 -preset medium -crf 23 -c:a aac -b:a 128k -movflags +faststart -pix_fmt yuv420p output/output.mp4
     ```