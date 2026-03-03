# OpenClaw Voice

A Flutter push-to-talk voice chat app that sends audio to a backend API and displays transcribed conversation history.

## Features

- Push-to-talk voice recording with clear state indicators (Idle / Recording / Uploading / Processing / Ready / Error)
- Chat history with user transcripts and assistant responses
- Bearer token authentication
- Configurable backend URL
- Optional voice reply from assistant
- Web-compatible (uses stub audio on web platform)
- Material 3 design, dark mode support

## Project Structure

```
lib/
  main.dart                     # App entry point, theme, routing
  models/
    chat_turn.dart              # ChatTurn data model
  services/
    api_service.dart            # HTTP client (Dio)
    db_service.dart             # SQLite persistence (in-memory on web)
    auth_service.dart           # Token + session ID via secure storage
  providers/
    auth_provider.dart          # Auth state (Riverpod)
    chat_provider.dart          # Chat state, recording flow
    settings_provider.dart      # App settings
  screens/
    login_screen.dart           # Bearer token entry
    chat_screen.dart            # Main voice chat UI
    settings_screen.dart        # Backend URL, voice toggle, clear history
  widgets/
    record_button.dart          # Animated record/stop button
    chat_bubble.dart            # User + assistant message bubbles
    state_indicator.dart        # Status pill in app bar
```

## Setup

### 1. Prerequisites

- Flutter SDK >= 3.11.0
- Dart SDK >= 3.0.0

### 2. Install dependencies

```bash
flutter pub get
```

### 3. Configure environment

Copy `.env.example` and note the values — they are entered at runtime in the app's Settings screen and Login screen:

```bash
cp .env.example .env.example  # no build-time env needed; config is in-app
```

### 4. Run on web

```bash
flutter run -d chrome
```

### 5. Run on Android / iOS

```bash
flutter run
```

### 6. Build for web (production)

```bash
flutter build web --release
```

## Usage

1. Launch the app.
2. On the **Login** screen, paste your bearer token and tap **Sign In**.
3. On the **Chat** screen, tap the microphone button to start recording.
   - On web, recording is simulated for 3 seconds automatically, then the stub audio is uploaded.
   - On native platforms, the same stub flow is used unless you integrate a real audio plugin.
4. Wait for Uploading -> Processing -> Ready states. The assistant's reply appears in the chat.
5. Tap the **Settings** icon to:
   - Toggle **Reply Voice** (request audio responses).
   - Change the **Backend URL** (default: `http://localhost:8080`).
   - **Clear** chat history.
   - **Sign Out**.

## API Contract

### POST /v1/voice-turn

Multipart form-data:

| Field           | Type   | Description                      |
|-----------------|--------|----------------------------------|
| audio           | file   | Audio file (webm/ogg/etc.)       |
| session_id      | string | Persistent session identifier    |
| client_turn_id  | string | UUID for idempotency             |
| reply_voice     | bool   | Whether to return audio response |

Response:

```json
{
  "turn_id": "string",
  "transcript": "string",
  "assistant_text": "string",
  "assistant_audio_url": "string|null",
  "duration_ms": 1234,
  "created_at": "2026-02-28T15:00:00Z"
}
```

### GET /v1/history?session_id=...

Response:

```json
{
  "items": [ /* array of turn objects */ ]
}
```

### Error format

```json
{
  "error": {
    "code": "string",
    "message": "string",
    "retryable": true
  }
}
```

## Dependencies

| Package                 | Purpose                        |
|-------------------------|--------------------------------|
| flutter_riverpod        | State management               |
| dio                     | HTTP client                    |
| sqflite                 | Local SQLite persistence       |
| flutter_secure_storage  | Token and session ID storage   |
| uuid                    | UUID generation                |
| path_provider           | Database file path             |

## Web Compatibility Notes

- `sqflite` does not support web browsers. The `DbService` automatically falls back to an in-memory list when `kIsWeb` is true.
- `flutter_secure_storage` works on web via `localStorage`.
- No native audio recording/playback packages are used — the record button simulates a 3-second recording on web and sends a stub byte array to the backend.
