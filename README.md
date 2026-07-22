# AI Voice Generator (local MVP)

Record your voice, save it as a local voice profile, type text, and
generate speech using that profile. Users, samples, profiles, and
generated audio all live on-device (SQLite + the filesystem). Speech
generation itself has two modes: a free on-device stand-in by default, or
real voice cloning via Fish Audio's API if you set it up (see below).

## One-time setup (do this first)

This repo currently contains only the `lib/` source and `pubspec.yaml` —
the native `android/` and `ios/` platform folders aren't generated yet.
From the project root, run:

```bash
flutter create --platforms=android,ios --org com.akaash --project-name ai_voice_generator .
```

`--project-name` is required here since the folder name (`AI-Voice-Changer`)
isn't a valid Dart identifier — this makes `flutter create` use the name
already set in `pubspec.yaml` instead of guessing from the folder. It only
adds the platform folders without touching anything in `lib/`. Then:

```bash
cp .env.example .env   # already present with safe local defaults
flutter pub get
flutter run
```

### Microphone permission (required for recording)

After `flutter create` generates the platform folders, add:

- **Android** — in `android/app/src/main/AndroidManifest.xml`, inside `<manifest>`:
  ```xml
  <uses-permission android:name="android.permission.RECORD_AUDIO" />
  ```
- **iOS** — in `ios/Runner/Info.plist`, inside the top-level `<dict>`:
  ```xml
  <key>NSMicrophoneUsageDescription</key>
  <string>Used to record your voice sample for your voice profile.</string>
  ```

Without these, `record`'s permission check will silently stay denied and
the recording screen will show the "microphone access needed" state.

## Tech stack

| Concern            | Package            | Why                                                             |
|---------------------|---------------------|------------------------------------------------------------------|
| State management    | `flutter_riverpod`  | Testable, no BuildContext coupling, easy to swap implementations |
| Routing             | `go_router`         | Declarative, deep-linkable routes per user/screen                |
| Local database      | `sqflite`           | Relational, handles the User → Sample → Profile → Audio links    |
| File storage        | `path_provider`     | App-sandboxed directories for audio files                        |
| Recording           | `record`            | Records straight to WAV (voice-clone uploads need WAV/MP3/FLAC)  |
| Playback            | `just_audio`        | Robust playback for the history screen                           |
| Text-to-speech (local)| `flutter_tts`     | Free, offline stand-in — generic system voice, not a real clone  |
| Voice cloning (cloud) | `http` + Fish Audio API | Free tier includes real cloning (most competitors gate it behind paid plans) |
| Config              | `flutter_dotenv`    | `.env`-based settings for the API key                            |

## Architecture

```
lib/
  core/
    config/env_config.dart        # typed .env access
    constants/app_constants.dart  # db/table names, route paths
    theme/app_theme.dart
    router/app_router.dart
    utils/id_generator.dart
  data/
    local/database_helper.dart    # sqflite schema + migrations hook
    models/                       # User, VoiceSample, VoiceProfile, GeneratedAudio
    repositories/                 # one per model, pure CRUD, no Flutter imports
  services/
    file_storage_service.dart     # all on-disk paths
    audio_recording_service.dart  # wraps `record`
    audio_playback_service.dart   # wraps `just_audio`
    tts/tts_service.dart          # abstract interface
    tts/local_tts_service.dart    # MVP implementation (flutter_tts)
  providers/                      # Riverpod: user_, recording_, voice_profile_, tts_
  presentation/screens/           # users/, recording/, generate/, history/
```

Data flows one way: `presentation` → `providers` → `services`/`data/repositories`
→ `data/local` or the filesystem. No screen talks to sqflite or `record`
directly.

### Using real voice cloning (Fish Audio)

This is now implemented, not just planned. By default (`TTS_PROVIDER=local`
or unset) the app uses a free on-device stand-in voice (`flutter_tts`) —
it speaks the text but doesn't sound like the recorded sample. To get
actual voice cloning:

1. Sign up at [fish.audio](https://fish.audio) and create an API key
   (account → API keys). Their `s2.1-pro-free` model tier is free and
   includes real voice cloning, unlike most competitors' free tiers.
2. In your local `.env` (copied from `.env.example`, gitignored), set:
   ```
   TTS_PROVIDER=cloud
   VOICE_CLONE_API_KEY=your-key-here
   ```
   Leave `VOICE_CLONE_API_BASE_URL` blank — it defaults to
   `https://api.fish.audio`.
3. Run `flutter pub get` (adds the `http` package) and rebuild.
4. Record a **new** voice sample. Recording creates a WAV file and, in
   cloud mode, immediately uploads it to Fish Audio to create a clone —
   this is a network call, so the recording screen shows a "Creating
   voice profile…" spinner while it runs. The returned clone ID is
   stored on the profile (`provider_reference_id`).
5. Generating speech from that profile now calls Fish Audio's `/v1/tts`
   with that clone ID and saves the returned MP3 locally, same as before.

Notes:

- Voice profiles created **before** switching to cloud mode have no
  clone ID and will keep using local TTS. Re-record under cloud mode to
  get a real clone for them.
- If the clone upload fails (bad network, bad key, provider rejects the
  sample), the sample itself is still saved, but the profile is flagged
  `VoiceProfileStatus.failed` and the recording screen shows an error
  instead of silently falling back.
- The relevant files if you want to swap in a different provider later:
  `services/voice_clone/fish_audio_voice_clone_service.dart` (clone
  creation) and `services/tts/cloud_voice_clone_tts_service.dart`
  (speech generation) — both implement small abstract interfaces
  (`VoiceCloneService`, `TtsService`), so a different provider is a new
  class plus one line in `providers/voice_profile_providers.dart` /
  `providers/tts_providers.dart`. No database or UI changes needed.

### Voice notes ("convert this recording to my cloned voice")

Also cloud-only. Fish Audio doesn't expose a direct audio-to-audio voice
conversion endpoint in their public API, so this is built as record →
transcribe → re-speak instead: on the Generate screen (only visible in
cloud mode), switch to "Voice note", record a clip, tap Transcribe (calls
Fish Audio's `/v1/asr` speech-to-text endpoint), then review/edit the
transcript and generate as usual. The original recording is deleted right
after transcription — only the text and the newly generated audio stick
around. Note this re-speaks the *words*, not the original recording's
exact pacing or emotional delivery — it's a transcription-and-resynthesis
pipeline, not a true voice changer. Relevant files:
`services/speech_to_text/fish_audio_speech_to_text_service.dart` and
`providers/voice_note_providers.dart`.

## Tests

```bash
flutter test
```

Covers:

- `test/data/models/` — `toMap`/`fromMap` round-trips for all 4 models.
- `test/data/repositories/` — CRUD for each repository, run against an
  **in-memory SQLite database** via `sqflite_common_ffi` (no device/emulator
  needed — see `test/support/test_database_helper.dart`).
- `test/data/cascade_delete_test.dart` — confirms deleting a user cascades
  to their samples/profiles/generated audio (this depends on
  `PRAGMA foreign_keys = ON`, easy to silently break if the schema changes).
- `test/services/file_storage_service_test.dart` — path generation, move,
  delete, all against a real temp directory (no path_provider mocking
  needed since the service takes its directories via constructor injection).

`sqflite_common_ffi` needs the system SQLite library present to run these
(`libsqlite3` — usually already there on macOS; on Linux CI you may need
`apt-get install libsqlite3-0`). UI/widget tests for the screens aren't
included yet — the repositories and services are what carry the real
logic risk in this MVP.

## Build status

Builds and runs on Android (emulator, Flutter 3.41.5 via FVM). Core flows
— record, save sample, create local profile, generate local-stub speech,
play/delete history — are working end-to-end.

The Fish Audio cloud cloning integration (data model, services, provider
wiring, UI) is fully implemented but **not yet run**, since it needs a
real API key to test. After adding your key per the section above, if
`flutter pub get`, recording, or generating turns up an error, paste it
and it'll get fixed directly.
# ai-voice-changer
