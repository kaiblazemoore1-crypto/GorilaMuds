# GORILAMUDS — Godot prototype

GORILAMUDS is an original standalone VR tag-style game prototype using Godot 4.8 and OpenXR. It is not affiliated with Gorilla Tag and does not use Gorilla Tag's copyrighted assets.

## Current prototype contents

- OpenXR startup with desktop preview fallback.
- Original low-poly outdoor test arena.
- A visible first-person avatar rig with a torso, shoulders, long connected arms, tracked palms, and wrist cuffs.
- Hand-contact arm-swing locomotion: pushing tracked palms against the ground, trunks, boulders, branches, and platforms moves the player in the opposite direction.
- Gravity, air momentum, friction, haptic contact feedback, and a left-thumbstick safety movement fallback.
- A 3D computer with `MODS` → `1 SOUNDBOARD`.
- A menu surface attached to the left hand; point at it with the right controller and press the trigger.
- MP3 discovery, alphabetical sorting, search, Play, Stop, Volume, Loop, and Reload Sounds.
- Automatic creation of `Android/data/com.gorilamuds.game/files/SoundBoard/Sounds` on Android, with an app-private data fallback if that external app folder is unavailable.

## Quest OpenXR setup

The Android export uses Gradle and the official Godot OpenXR Vendors plugin (Meta Quest option). The GitHub Actions workflow downloads the plugin release into the build workspace, installs it into `GodotProject/addons/godotopenxrvendors`, and exports with `GodotOpenXRMeta` enabled. No Unity license is required.

## Build

Open **Actions → Build GORILAMUDS Quest APK → Run workflow**. When the run succeeds, download the `GORILAMUDS-Quest-APK` artifact.

## Reference project note

The uploaded `Spring 22 By Vo1d.rar` is a Unity project containing Oculus/Unity XR assemblies and Photon networking/voice assemblies. Those Unity libraries are not loadable in Godot, so they are being treated as reference material only, not copied into this project.

## Current limitations

This is an early source prototype, not a finished or headset-tested game. The hand-push locomotion and wrist menu need Quest testing and tuning. SoundBoard playback is local to the wearer. Other players will not hear sounds yet; that requires a real multiplayer voice provider and mixing the SoundBoard audio into this game's outgoing voice stream. It does not create a system-wide virtual microphone for other Quest apps. Public/private online rooms are not connected to a server yet.

The Android package targets arm64 and Meta OpenXR for Quest 2, Quest 3/3S, and Quest Pro. It still requires actual device testing before compatibility can be confirmed.
