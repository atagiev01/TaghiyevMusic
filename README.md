# TaghiyevMusic

A retro-inspired iPhone music player built with SwiftUI. Import songs from the Files app and play them locally.

## Run

1. Open `Sonora.xcodeproj` in Xcode.
2. Select the `Sonora` scheme and an iPhone simulator.
3. Build and run the app.

Tap the `+` button to select one or more audio files in Files. The app copies selected songs into its private library so they remain available on the next launch.

The player supports play/pause, previous/next, shuffle, repeat, favorites, and seeking. Playback can continue in the background, with controls on the iPhone Lock Screen and Control Center.

Swipe horizontally between the player and library pages. The library page keeps a compact player with play/pause and previous/next controls visible while a track is selected.

An animated equalizer appears beside the active track while audio is playing and stops when playback is paused.

The player page uses a full-screen dark layout with album art, a seekable animated waveform, tactile transport controls, volume and AirPlay utilities, and an expandable Up Next queue.
