# GORILAMUDS

GORILAMUDS is an original standalone VR tag-style game prototype for Meta Quest. The project is now being rebuilt with **Godot 4.8 + OpenXR**; the old Unity starter ZIP is retained only as an archive.

## Godot project

The active source is in `GodotProject/`.

Current prototype features:
- OpenXR startup and desktop preview fallback.
- Original low-poly outdoor test arena.
- Two tracked XR controllers and an early hand-push locomotion prototype.
- In-game computer: `MODS → 1 SOUNDBOARD`.
- Left-hand-attached SoundBoard menu, operated by pointing with the right controller and pressing its trigger.
- MP3 scanning, alphabetical listing, search, Play, Stop, Volume, Loop, and Reload Sounds.
- Automatic creation of the requested Android app-specific folder:
  `Android/data/com.gorilamuds.game/files/SoundBoard/Sounds/`
  with a private app-data fallback if Android denies the external app-folder path.

## Build a Quest APK

No Unity license or Unity secrets are needed.

1. Open the **Actions** tab.
2. Select **Build GORILAMUDS Quest APK**.
3. Click **Run workflow**.
4. When it succeeds, download the **GORILAMUDS-Quest-APK** artifact from that workflow run.

The workflow downloads Godot 4.8 stable, matching Android export templates, and the official Godot OpenXR Vendors 5.2.1 addon; it then enables the Meta OpenXR plugin in the Android export preset and exports an arm64 Quest APK. This Meta plugin step was added because the earlier APK included the generic OpenXR loader but did not include Meta-specific vendor support.

## Important current limitations

This is an early source prototype, not a finished or headset-tested game. Hand-push locomotion and the hand-menu pointer require real Quest testing and tuning. The SoundBoard currently plays locally for the wearer. **Other players will not hear sounds yet**: that requires an actual multiplayer voice provider and mixing the SoundBoard audio into this game's outgoing voice stream. It does not create a system-wide virtual microphone for other Quest apps. Public/private online rooms are not connected to an online server yet.

The APK is intended as a common Android/OpenXR arm64 build for Quest 2, Quest 3, Quest 3S, and Quest Pro, but compatibility must be verified on each headset.

Only original or properly licensed assets are used. GORILAMUDS is not affiliated with Gorilla Tag.
