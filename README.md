# GORILAMUDS

GORILAMUDS is an original standalone VR tag-style game prototype for Meta Quest.

## Starter project archive

Download **GorilaMuds_Unity_Starter.zip** from the ChatGPT conversation attachment, then extract it and upload the extracted `GorilaMuds` folder contents to this repository. The archive contains the Unity project source.

## Included in the starter project

- Quest/OpenXR project configuration
- Runtime-generated prototype arena and in-game computer
- `MODS → 1 SoundBoard` activation
- Hand-mounted SoundBoard with MP3 scanning, alphabetical list, search, Play, Stop, Volume, Loop, and Reload Sounds
- Private-room keypad and multiplayer/voice transport integration interfaces
- Unity Editor menu item to generate a starter scene and build an Android APK

## Sound files

The app creates its own app-specific folder at runtime:

`Android/data/com.gorilamuds.game/files/SoundBoard/Sounds/`

Place MP3 files there and press **Reload Sounds**.

## Build status

This is a starter prototype, not a finished or device-tested game. Multiplayer rooms and voice transport still need a real networking provider. The SoundBoard can play locally; to let other players in GORILAMUDS hear it, its audio must be mixed into this game's outgoing voice-chat stream. This is not a system-wide virtual microphone for other Quest apps.

Build an APK from Unity using **GORILAMUDS → Build → Build Quest APK** after installing the Android Build Support modules and configuring OpenXR for your Quest target.

Only use original or properly licensed assets. GORILAMUDS is not affiliated with Gorilla Tag.
