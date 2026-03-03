# OpenClaw Voice

A Flutter push-to-talk voice chat app for OpenClaw. Tap to record, upload audio to the backend, and get a text (and optional audio) reply — displayed in a persistent chat thread.

## Features

- Push-to-talk recording — tap to start, tap to stop
- Clear status indicators: Idle / Recording / Uploading / Processing / Ready / Error
- Chat history with user transcripts and assistant replies
- Optional voice reply from assistant
- Bearer token authentication
- Configurable backend URL
- Local chat history persisted across sessions (SQLite on native, in-memory on web)
- Material 3 design with dark mode support

## Project Structure

```
openclawvoice/
├── SPEC.md                         # Full product & technical specification
├── app/                            # Flutter app
│   └── lib/
│       ├── main.dart               # App entry point, theme, routing
│       ├── models/
│       │   └── chat_turn.dart      # ChatTurn data model
│       ├── services/
│       │   ├── api_service.dart    # HTTP client (Dio)
│       │   ├── auth_service.dart   # Token + session ID storage
│       │   ├── db_service.dart     # SQLite persistence
│       │   └── audio_recorder_service.dart  # Audio recording (stubbed)
│       ├── providers/
│       │   ├── auth_provider.dart
│       │   ├── chat_provider.dart
│       │   └── settings_provider.dart
│       ├── screens/
│       │   ├── login_screen.dart
│       │   ├── chat_screen.dart
│       │   └── settings_screen.dart
│       └── widgets/
│           ├── record_button.dart
│           ├── chat_bubble.dart
│           └── state_indicator.dart
└── stub-server/                    # Node.js stub backend for local development
    ├── index.js
    └── package.json
```

## Getting Started

### Prerequisites

- Flutter SDK >= 3.11.0
- Node.js >= 18 (for stub server)

### Run the stub server

```bash
cd stub-server
npm install
node index.js
# Runs on http://localhost:8080
```

The stub server accepts any non-empty Bearer token and returns randomized fake transcripts and responses. No real OpenClaw connection required for local development.

### Run the Flutter app

```bash
cd app
flutter pub get
flutter run
```

On first launch:
1. Enter any Bearer token on the Login screen (stub server accepts anything)
2. Set the backend URL in Settings to `http://localhost:8080`
3. Tap the record button to simulate a voice turn

### Build for iOS

```bash
cd app
flutter build ios --release
```

### Build for web

```bash
cd app
flutter build web --release
```

## API Contract

The app talks to a backend over two endpoints:

### POST /v1/voice-turn

Multipart form-data:

| Field          | Type   | Description                        |
|----------------|--------|------------------------------------|
| audio          | file   | Audio file (m4a / wav)             |
| session_id     | string | Persistent session identifier      |
| client_turn_id | string | UUID for idempotency               |
| reply_voice    | bool   | Whether to return audio response   |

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

```json
{
  "items": [
    {
      "turn_id": "string",
      "user_transcript": "string",
      "assistant_text": "string",
      "assistant_audio_url": "string|null",
      "created_at": "string"
    }
  ]
}
```

### Error format

```json
{
  "error": {
    "code": "UPLOAD_FAILED|TRANSCRIBE_FAILED|TIMEOUT|UNAUTHORIZED|SERVER_ERROR",
    "message": "Human-readable message",
    "retryable": true
  }
}
```

## Current Status

| Feature                        | Status        |
|-------------------------------|---------------|
| Flutter app scaffold           | Done          |
| Chat UI + state machine        | Done          |
| Stub server                    | Done          |
| Auth + secure storage          | Done          |
| SQLite persistence             | Done          |
| Real mic recording (native)    | Stubbed — TODO |
| Audio playback                 | TODO          |
| Real OpenClaw backend          | TODO          |

## Dependencies

| Package                 | Purpose                          |
|-------------------------|----------------------------------|
| flutter_riverpod        | State management                 |
| dio                     | HTTP client                      |
| sqflite                 | Local SQLite persistence         |
| flutter_secure_storage  | Token and session ID storage     |
| uuid                    | UUID generation                  |
| path_provider           | Database file path               |

## TODO (Deferred)

- Wire in real microphone recording using the `record` plugin
- Audio playback for assistant voice replies using `just_audio`
- Connect stub server to real OpenClaw backend
- Wake word / always-on listening (non-goal for v1)
- Multi-device session sync (non-goal for v1)
