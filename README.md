# MusicSpectrum v1.1.3 - integration draft

This is a source-code draft, **not a verified build**. It is not a drop-in replacement for the existing working project without review.

## Included
- Japanese/English toggle scaffold (currently only status changes language; full translation incomplete)
- GitHub Releases latest version check
- Playlist: add files, next track (not persisted)
- Spectrum bar counts: 8/16/32/64/128
- Three visual modes: bars, mirrored bars, animated wave-like bars
- FPS counter
- Text error logging
- Video capture: 15 fps, max 20 seconds, MP4 without audio using FFmpeg; capture API requires validation on Windows
- Lua hooks and camera zoom

## Known incomplete items
- BPM detection is currently a 120 BPM placeholder; replace with the working algorithm from your original SpectrumAnalyzer.hx.
- The Japanese/English toggle does not yet translate every button.
- Recording has no audio and may not capture GPU-rendered content on some OpenFL backends.
- Haxe/Windows build and runtime tests were not available in this environment.
- The project's font and music assets are not included. Copy your existing assets into assets/fonts and assets/music.
- This code is intended as a reviewable starting point, not a production release.

## Build
`lime test windows`

FFmpeg must be available on PATH for MP3/OGG analysis and recording. Check the generated log on failures.
