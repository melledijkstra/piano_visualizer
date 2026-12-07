# Piano Visualizer — Agent Guide

Godot 4.7 (GDScript, Forward Plus) 2D falling-notes piano visualizer with MIDI parsing, synchronized audio playback, shaders, GPU particles, and Movie Maker export.

## Verification Loop

Run all checks after modifying `.gd` or `.tscn` files:

```bash
gdformat --check *.gd components/*.gd globals/*.gd tests/*.gd _debug/*.gd
gdlint .
godot --headless res://tests/test_runner.tscn
```

- `gdlint` and `gdformat` come from `gdtoolkit` (`pip install gdtoolkit`); config lives in `.gdlintrc` and `.editorconfig`.
- `tests/test_runner.tscn` auto-discovers every `test_*` method in `TEST_SUITES` and exits `0` on pass, `1` on failure.
- Add new test suites to `TEST_SUITES` in `tests/test_runner.gd` and extend `RefCounted` with `reset_failures()` / `failures`.
- Missing tools in a Linux/cloud VM? Run `bash scripts/setup-env.sh` (also invoked automatically via `.agents/environment.json`).

## Headless Movie Maker Rendering (Linux / Cloud VM)

`--headless` uses Godot's `Dummy` display driver and cannot capture frames. Render Movie Maker clips under Xvfb with Mesa Lavapipe software Vulkan (`scripts/setup-env.sh` installs `xvfb`, `mesa-vulkan-drivers`, and `ffmpeg`):

```bash
xvfb-run -a -s "-screen 0 1920x1080x24" godot --write-movie output/render.avi --fixed-fps 30 --quit-after 450
ffmpeg -y -i output/render.avi -c:v libx264 -preset medium -crf 18 -c:a aac -b:a 192k -movflags +faststart -pix_fmt yuv420p output/render.mp4
```

- **Visual change evidence (remote / Antigravity sessions):** After any visual change (particles, shaders, notes, keyboard, layout), always generate a before/after PNG, animated GIF, and MP4 clip via Movie Maker + `ffmpeg`, present them as a user-facing artifact, and attach them to the PR by pushing media to the orphan `pr-previews` branch (`pr<N>/...`) and embedding the `raw.githubusercontent.com` / `?raw=true` links in the PR body.

## Architecture & Scene Signal Flow

Runtime orchestration is wired via signals in `render.tscn` (the main scene, `uid://cnsjr0nnq4dun`):

- `MIDISequencer` (`midi_sequencer.gd`) owns playback time (`current_time` starts at `-2.0` for lead-in) and loads MIDI via `MidiFileParser` -> `MidiPreprocessor.preprocess()` -> `Song`.
  - Emits `song_loaded(Song)` -> `HUD._on_song_loaded`, `NoteField._on_song_loaded`.
  - Emits `time_updated(float)` -> `HUD._on_time_updated`, `NoteField._on_time_updated`, `AudioPlayer._on_midi_sequencer_time_updated`.
- `NoteField` (`note_field.gd`) spawns and moves `NoteNode` (`components/Note.tscn`) aligned to `%VisualKeyboard` (`components/keyboard.gd`).
  - Emits `note_hit_target(NoteData)` -> `HUD._on_note_hit_target`, `ParticleManager._on_note_hit_target`.
  - Emits `finished` -> `Main._on_finish` (`render.gd`, waits `outro_time` then quits).
- `HUD` controls (`SpeedSlider`, `TimelineSlider`, `PlayPauseBtn`) emit signals to `NoteField`, `MIDISequencer`, and `AudioPlayer`.
- `Globals` autoload (`globals/constants.gd`) defines `KEY_COUNT` (88), `NOTES_IN_OCTAVE` (12), and `NOTE_NAMES`.
- `SceneSwitcher` (`globals/scene_switcher.gd`) passes parameters (`selected_file`) from `settings.tscn` to `render.tscn`.

## Project Conventions & Gotchas

- **Godot 4.7 UIDs:** Every script/shader/scene has a sibling `.uid` file tracked in git. Preserve existing `.uid` files when editing; when renaming or moving resources, update both `.uid` and `ext_resource` references in `.tscn` files.
- **Scene wiring:** Signal connections and `%UniqueName` node references (`%VisualKeyboard`, `%SimulationInfo`, `%SongInfo`, `%SpeedSlider`, `%TimelineSlider`) live in `render.tscn`. Verify both script and `.tscn` when renaming exported vars, signals, or handler methods.
- **Movie Maker mode:** `render.gd` frees every node in global group `hidden_from_movie` (`DebugMenu`, `HUD`) when `OS.has_feature("movie")` is true. Keep UI-only controls in that group.
- **Git LFS assets:** Images (`.png`, `.svg`) and audio (`.wav`, `.mp3`) are tracked via Git LFS (`.gitattributes`). In environments without `git lfs pull`, Godot headless import logs errors on LFS pointer files; pure-GDScript tests in `tests/test_runner.tscn` still run cleanly.
- **Vendored addons:** Treat `addons/` (`midi-parser`, `debug_menu`) as third-party code; `.gdlintrc` excludes `addons/`.
- **GDScript style:** Tabs for indentation (`.editorconfig`), static typing on function signatures and member variables, and Godot's class definition order (`signal` -> `@export` -> `var` -> `@onready var` -> functions).
- **Stateless preprocessing:** Keep `MidiPreprocessor.preprocess()` free of mutable `static` state so repeated calls (tests, song switching) stay isolated.
