# GORILAMUDS

GORILAMUDS is an original standalone VR tag-style game prototype for Meta Quest.

## Project source

The Unity starter project is packaged in **GorilaMuds_Unity_Starter.zip** in this repository. Extract it and open the inner `GorilaMuds` folder in Unity Hub.

The project includes:
- Quest/OpenXR project configuration
- Runtime-generated prototype arena and in-game computer
- `MODS → 1 SoundBoard` activation
- Hand-mounted SoundBoard with MP3 scanning, alphabetical list, search, Play, Stop, Volume, Loop, and Reload Sounds
- Private-room keypad and multiplayer/voice transport integration interfaces
- Unity Editor menu item to generate a starter scene and build an Android APK

## Sound files

The app creates its own app-specific folder at runtime:

`Android/data/com.gorilamuds.game/files/SoundBoard/Sounds/`

Place MP3 files there and press **Reload Sounds** in the SoundBoard.

## Build status

This is a starter prototype, not a finished or device-tested game. Multiplayer rooms and voice transport still need a real networking provider. The SoundBoard can play locally; to let other players in GORILAMUDS hear it, its audio must be mixed into this game's outgoing voice-chat stream. This is not a system-wide virtual microphone for other Quest apps.

Build an APK from Unity using **GORILAMUDS → Build → Build Quest APK** after installing the Android Build Support modules and configuring OpenXR for your Quest target.

Only use original or properly licensed assets. GORILAMUDS is not affiliated with Gorilla Tag.