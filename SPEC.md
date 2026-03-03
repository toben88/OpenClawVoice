# OpenClaw Voice iPhone App (Flutter) — Product & Technical Specification

Last updated: 2026-02-28
Owner: Master
Status: Ready for implementation

## 1) Goal
Build a simple iPhone voice chat app for OpenClaw using Flutter.

**Important constraint:**
- Not a live conversational mode (no Claude-style always-on/full-duplex voice).
- Use **push-to-talk, turn-based** interaction.

## 2) Non-Goals (v1)
- No wake-word.
- No interrupt/barge-in while assistant is speaking.
- No background always-listening.
- No phone-call/telephony integration.
- No multi-device sync.

## 3) User Experience

### Primary flow
1. User taps and holds (or taps start/stop) to record voice.
2. App shows recording timer + waveform/level indicator.
3. User stops recording.
4. App uploads audio to backend endpoint.
5. App receives:
   - transcript (what user said)
   - assistant text reply
   - optional TTS audio URL/file
6. App displays transcript + assistant reply in chat thread.
7. User can tap play on assistant audio.
8. Repeat.

### UX requirements
- One-handed usage.
- Big record button.
- Clear states: Idle, Recording, Uploading, Processing, Ready, Error.
- Retry on failed upload.
- Keep prior messages in local history.

## 4) Platforms
- Flutter app targeting iOS first.
- Android optional later (code should remain cross-platform where possible).

## 5) Architecture

## 5.1 Client
- Flutter UI + state management (Riverpod or Bloc; choose one consistently).
- Audio capture plugin (recommended: `record`).
- Audio playback plugin (recommended: `just_audio`).
- HTTP client (recommended: `dio`).
- Local persistence (recommended: `isar` or `sqflite`).

## 5.2 Backend adapter
App should call a small backend adapter service that talks to OpenClaw.

Reason:
- Keeps OpenClaw tokens/credentials off phone.
- Lets us normalize responses.
- Easier auth/rate limiting.

## 5.3 OpenClaw integration strategy
Two acceptable approaches:
1. Backend sends audio as message to OpenClaw channel/session and reads response.
2. Backend calls OpenClaw APIs/tools directly (preferred if available in deployment).

v1 requirement: backend returns one normalized response payload (defined below).

## 6) API Contract (App ↔ Backend)

## 6.1 POST /v1/voice-turn
`multipart/form-data`
- `audio`: file (m4a or wav)
- `session_id`: string
- `client_turn_id`: string (uuid)
- `reply_voice`: bool (default true)

Response JSON:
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

## 6.2 GET /v1/history?session_id=...
Response:
```json
{
  "items": [
    {
      "turn_id": "string",
      "user_transcript": "string",
      "assistant_text": "string",
      "assistant_audio_url": "string|null",
      "created_at": "..."
    }
  ]
}
```

## 6.3 Error format
```json
{
  "error": {
    "code": "UPLOAD_FAILED|TRANSCRIBE_FAILED|TIMEOUT|UNAUTHORIZED|SERVER_ERROR",
    "message": "Human-readable message",
    "retryable": true
  }
}
```

## 7) Audio Requirements
- Input format accepted by backend: `m4a` (AAC) preferred, wav fallback.
- Max recording length v1: 90 seconds.
- Max upload size v1: 10 MB.
- Playback must support pause/resume/seek.

## 8) Security & Privacy
- App auth: short-lived bearer token from backend auth flow.
- Store tokens in iOS Keychain (via `flutter_secure_storage`).
- TLS required.
- No OpenClaw provider keys in mobile app.
- Backend should redact sensitive logs.

## 9) Reliability
- Network timeout: 30s upload, 90s processing.
- Automatic retry once for transient failures; then manual retry option.
- Idempotency key: `client_turn_id` prevents duplicate turns.

## 10) Minimal Screens
1. Onboarding/Login screen.
2. Main Voice Chat screen.
3. Settings screen:
   - Reply with voice on/off
   - Clear local history
   - Backend URL (debug only)

## 11) Data Model (client)
- `ChatTurn`:
  - `turnId`
  - `sessionId`
  - `userTranscript`
  - `assistantText`
  - `assistantAudioUrl`
  - `status` (sent/failed)
  - `createdAt`

## 12) Acceptance Criteria (v1)
1. User can record and submit audio from iPhone.
2. Turn completes with text response in <= 12s median on Wi-Fi (excluding model variance).
3. Assistant audio plays when provided.
4. Failed uploads can be retried successfully.
5. Previous turns persist after app restart.
6. No background recording behavior.

## 13) Implementation Plan

Phase 1 (MVP, ~3-5 days)
- Project scaffold
- Record audio
- Upload endpoint integration
- Render transcript + text
- Local turn list

Phase 2 (v1 hardening, ~3-7 days)
- Playback controls
- Retry/error UX
- Auth/token handling
- Logging and analytics hooks
- Basic test coverage

## 14) Testing
- Unit tests: state transitions (idle→recording→uploading→ready/error).
- Integration test: mocked backend success + failure.
- Manual iOS tests: interruptions (phone call), AirPods/Bluetooth route changes.

## 15) Build Instructions for Claude Code

Use this exact build target:
- Create Flutter app in `/home/toben/.openclaw/workspace/openclawvoice/app`.
- Implement v1 per this SPEC only (no live full-duplex voice).
- Include README with setup/run steps.
- Add `.env.example` for backend URL and auth token.
- Add TODO section listing deferred features (wake word, streaming).

Definition of Done:
- App runs on iOS simulator.
- Can record, upload to stub endpoint, display response, and play returned audio.
- Clean architecture and documented folder structure.
