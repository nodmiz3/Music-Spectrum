# MusicSpectrum v1.1.3

Source draft built from the v1.1.2 integration draft.

## Included
- Project version and update-check version set to 1.1.3
- Playlist: add track, next track, playback controls
- Spectrum bar counts: 8, 16, 32, 64, 128
- Spectrum modes: bars, mirrored bars, wave-like animation
- FPS display, text error log, update checker
- Video capture draft (silent MP4, FFmpeg required)
- Lua camera callbacks, fullscreen mode
- Language toggle scaffold

## Limitations
- Not compiled or run on Windows. No working build is claimed.
- The BPM/offset methods currently return fixed placeholders. Preserve/restore your existing analyzer for real detection.
- Language switching is partial, not full UI translation.
- Video capture may need an OpenFL render-backend-specific implementation; audio is not recorded.
- Your original font and audio assets are not included.
- No ConfigManager or config.txt is used.

Run `lime test windows` after reviewing and merging with your existing project. Keep a backup of your original project.
