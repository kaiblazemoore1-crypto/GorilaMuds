# GORILAMUDS

GORILAMUDS is an original standalone VR tag-style game prototype for Meta Quest.

## Project source

The Unity starter project is stored in `GorilaMuds_Unity_Starter.zip`. GitHub Actions extracts this archive before building.

## Included in the starter prototype

- Runtime-generated placeholder arena and in-game computer
- `MODS → 1 SoundBoard` activation
- Hand-mounted SoundBoard with MP3 scanning, alphabetical list, search, Play, Stop, Volume, Loop, and Reload Sounds
- Basic arm-swing locomotion prototype
- Private-room keypad and multiplayer/voice transport integration interfaces
- Unity Editor menu item to generate a starter scene and build an Android APK

## Build a Quest APK

The GitHub Actions workflow is in `.github/workflows/main.yml`.

1. Activate a Unity Personal license in Unity Hub. In Unity Hub, open **Preferences → Licenses → Add → Get a free Personal license**.
2. Copy the generated `Unity_lic.ulf` file contents. Typical locations are:
   - Windows: `C:\\ProgramData\\Unity\\Unity_lic.ulf`
   - macOS: `/Library/Application Support/Unity/Unity_lic.ulf`
   - Linux: `~/.local/share/unity3d/Unity/Unity_lic.ulf`
3. In this repository, open **Settings → Secrets and variables → Actions** and add three repository secrets:
   - `UNITY_LICENSE`: the complete contents of `Unity_lic.ulf`
   - `UNITY_EMAIL`: the email address for the Unity account
   - `UNITY_PASSWORD`: the Unity account password
4. Open **Actions → Build GORILAMUDS Quest APK → Run workflow**.
5. When the build succeeds, download the `GORILAMUDS-Quest-APK` artifact from that workflow run.

Never commit the .ulf file or paste your license, account password, or other secrets into an issue or chat. See the [GameCI activation guide](https://game.ci/docs/github/activation/) and [builder guide](https://game.ci/docs/github/builder/) for the current process.

## Sound files

The app creates its app-specific folder at runtime:

`Android/data/com.gorilamuds.game/files/SoundBoard/Sounds/`

Place MP3 files there and press **Reload Sounds** in the SoundBoard.

## Current limitations

This is a starter prototype, not a finished or device-tested game. The arena and player visuals are placeholders rather than a finished Gorilla Tag-style world. The multiplayer room and voice interfaces are adapter points: an actual online networking and voice provider still needs to be implemented and configured. The SoundBoard currently plays locally; to let other players in GORILAMUDS hear it, its audio must be mixed into this game's outgoing voice-chat stream. It does not create a system-wide virtual microphone for other Quest apps.

A successful Android APK build alone does not prove that OpenXR setup, controller tracking, or Quest runtime behavior is correct; those still need headset testing.

Only use original or properly licensed assets. GORILAMUDS is not affiliated with Gorilla Tag.
