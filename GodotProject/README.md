# GORILAMUDS — Godot prototype

GORILAMUDS is being rebuilt as an original low-poly VR tag-style game prototype using Godot 4.8 and OpenXR. It is not affiliated with Gorilla Tag and does not use Gorilla Tag's copyrighted assets.

## Current prototype contents

- OpenXR startup with a desktop preview fallback.
- A small original low-poly outdoor test arena.
- Two tracked XR controllers and an early hand-push locomotion prototype.
- A 3D computer with `MODS` → `1 SOUNDBOARD`.
- A menu surface attached to the left hand; point at it with the right controller and press the trigger.
- MP3 discovery, alphabetical sorting, search, Play, Stop, Volume, Loop, and Reload Sounds.
- Automatic creation of `Android/data/com.gorilamuds.game/files/SoundBoard/Sounds` on Android, with an app-private data fallback if that external app folder is unavailable.

## Build

The repository workflow downloads the official Godot 4.8 stable editor and matching Android export templates, installs Android SDK/JDK tools on the GitHub runner, then exports `build/GORILAMUDS-Quest.apk`. No Unity license is required.

## Current limitations

This is an early source prototype, not a finished or headset-tested game. The hand-push locomotion needs tuning against real Quest tracking. The menu interaction needs in-headset testing. The current sound playback is local to the wearer. **Other players will not hear sound yet**: that requires an actual multiplayer voice provider and mixing captured SoundBoard audio into this game's outgoing voice stream. This is not a system-wide virtual microphone for other Quest apps. Public/private online rooms are not connected to a server yet.

The Android package is arm64 and OpenXR-enabled. It is intended as a common Android/OpenXR build for Quest 2, Quest 3, Quest 3S, and Quest Pro, but support must be verified on each headset before claiming compatibility.


CI pipeline note: the Godot 4.8 Quest APK workflow is configured in `.github/workflows/main.yml`.
