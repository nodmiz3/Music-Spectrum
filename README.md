# MusicSpectrum

A customizable music spectrum visualizer for Windows, built with HaxeFlixel, OpenFL, and Haxe.

MusicSpectrum plays music, displays a 32-bar spectrum, and supports beat-synchronized camera effects and Lua scripts.

> **Release:** v1.1.0 (planned)  
> **Platform:** Windows 10 / 11  
> **Status:** Verify the release build and packaged features before publishing.

## Features

- MP3, OGG, and WAV music playback
- 32-bar spectrum visualization
- Direct analysis of supported 16-bit PCM WAV files
- MP3/OGG analysis through FFmpeg conversion
- Warnings when FFmpeg is missing or analysis fails
- Automatic BPM and beat-offset estimation, with manual adjustments
- Beat-synchronized camera zoom
- Lua scripting with `onUpdate(elapsed)` and `onBeatHit()`
- Camera movement, rotation, and zoom through Lua variables
- Playback controls: play/pause, stop, volume, speed, and looping
- Fullscreen spectrum view
- `vcr.ttf` interface font

> BPM and offset detection are estimates. Some audio formats may play even when spectrum analysis is unavailable.

## Download and install

1. Download `MusicSpectrum-v1.1.0-Windows.zip` from the project's GitHub Releases page once published.
2. Extract the entire ZIP archive into a folder.
3. Run `MusicSpectrum.exe` from the extracted folder.
4. Keep the included `assets`, `scripts`, and supporting library files alongside the executable.

Do not run the executable directly from inside the ZIP archive.

## FFmpeg and audio formats

| Audio format | Playback | Spectrum analysis |
| --- | --- | --- |
| WAV (16-bit PCM, mono/stereo) | Supported | Direct analysis; FFmpeg not required |
| MP3 | Supported | FFmpeg required |
| OGG | Supported | FFmpeg required |
| Other WAV encodings | Depends on playback support | Not supported by the direct WAV parser |

To check whether FFmpeg is available, open PowerShell and run:

```powershell
ffmpeg -version
```

If the command is not recognized, install FFmpeg and make sure `ffmpeg` is available on your system PATH. Restart MusicSpectrum after changing PATH.

**Note:** FFmpeg is used for spectrum analysis of MP3/OGG files. A missing FFmpeg installation should produce a warning instead of silently failing.

## Controls

Use the on-screen buttons to open music, play or pause, stop, change volume, adjust playback speed, toggle looping, and change BPM or beat offset.

- **Open File:** Select a music file.
- **Default:** Load the bundled default track, if available.
- **Auto Detect:** Estimate BPM and beat offset from analyzable audio.
- **Reset Beat:** Restore the last detected BPM and offset.
- **Fullscreen:** Show the spectrum-focused view.
- **F11:** Toggle fullscreen mode.

## Lua scripting

Place `.lua` files in the `scripts` folder next to the executable. Scripts are loaded when MusicSpectrum starts.

Example folder structure:

```text
MusicSpectrum/
├── MusicSpectrum.exe
├── assets/
│   ├── fonts/
│   │   └── vcr.ttf
│   └── music/
│       └── song.ogg
└── scripts/
    ├── camera.lua
    └── beat.lua
```

### Example: `scripts/beat.lua`

```lua
local time = 0

function onUpdate(elapsed)
    time = time + elapsed
    camAngle = camAngle * math.max(0, 1 - elapsed * 5)
end

function onBeatHit()
    if curBeat % 4 == 0 then
        camAngle = 5
    else
        camAngle = -5
    end
end
```

### Script API

| Name | Purpose |
| --- | --- |
| `onUpdate(elapsed)` | Called every frame; `elapsed` is time since the previous frame in seconds |
| `onBeatHit()` | Called when the detected or configured beat changes during playback |
| `curBeat` | Current beat index, starting at 0 |
| `camX`, `camY` | Camera position values |
| `camAngle` | Camera rotation in degrees |
| `camZoom` | Camera zoom value |

**Important:** Multiple scripts that modify the same camera value may override each other. Setting `camZoom` from Lua can override the built-in BPM zoom effect. Only use Lua scripts from trusted sources.

## Troubleshooting

### Music plays, but the spectrum does not move

- For MP3 or OGG, check that FFmpeg is installed and accessible with `ffmpeg -version`.
- For WAV, try a **16-bit PCM** mono or stereo file.
- Read the warning shown in MusicSpectrum. An unsupported WAV encoding or failed conversion may prevent analysis.

### Lua script does not run

- Check that the file ends in `.lua` and is inside `scripts` next to `MusicSpectrum.exe`.
- Start the app from its extracted folder so the relative `scripts` path resolves correctly.
- Check console output for Lua load or update errors.

### The beat does not match the music

Use the BPM and Offset controls to adjust the automatically estimated values.

## Build from source (Windows)

Install Haxe, Lime, OpenFL, HaxeFlixel, hxcpp, and `linc_luajit`, plus the Windows C++ build tools. From the project directory:

```powershell
haxelib install linc_luajit
lime test windows
```

To make a release build:

```powershell
lime build windows -release
```

Package the complete runtime output folder, not only the `.exe` file. Include the `scripts` directory and any external assets required by your build.

## Known limitations

- The current distribution targets Windows; iOS and HTML5 are not included.
- Direct WAV analysis supports 16-bit PCM audio only.
- MP3/OGG spectrum analysis requires FFmpeg.
- BPM and beat-offset detection may be inaccurate for some tracks.
- Lua support and packaged file paths should be tested in the final release ZIP.

## Feedback and bug reports

If you find a bug, open a GitHub Issue and include:

1. What you expected to happen
2. What actually happened
3. Your audio format (WAV, MP3, or OGG)
4. Whether `ffmpeg -version` works
5. Any warning text or error log

## License

See the `LICENSE` file included with the repository for the project's license terms. Check third-party font, audio, and library licenses before redistribution.
