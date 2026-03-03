const express = require('express');
const multer = require('multer');
const cors = require('cors');
const { randomUUID } = require('crypto');

const app = express();
const upload = multer({ storage: multer.memoryStorage() });

app.use(cors());
app.use(express.json());

// In-memory history store: session_id -> [turn, ...]
const history = {};

const FAKE_TRANSCRIPTS = [
  "What's the weather like today?",
  "Remind me about my meeting tomorrow.",
  "How do I fix a null pointer exception?",
  "Tell me a joke.",
  "What time is it in Tokyo?",
  "Summarize the latest news.",
  "Help me write a professional email.",
  "What's the capital of France?",
];

const FAKE_RESPONSES = [
  "I don't have real-time weather data, but I can help you find a weather service!",
  "I'll set a reminder for your meeting tomorrow at 9 AM. Is that the right time?",
  "A null pointer exception usually means you're trying to use a reference that hasn't been initialized. Check that your object isn't null before calling methods on it.",
  "Why don't scientists trust atoms? Because they make up everything!",
  "Tokyo is in the JST timezone (UTC+9). If it's noon here on the East Coast, it's 2 AM the next day in Tokyo.",
  "Here's a quick summary: markets were mixed today, tech stocks led gains, and there's a new climate agreement in progress.",
  "Sure! Start with a professional greeting, state your purpose clearly in the opening sentence, keep it concise, and end with a clear call to action.",
  "The capital of France is Paris.",
];

// Auth middleware (accepts any non-empty bearer token)
function requireAuth(req, res, next) {
  const auth = req.headers.authorization || '';
  if (!auth.startsWith('Bearer ') || auth.length < 10) {
    return res.status(401).json({
      error: { code: 'UNAUTHORIZED', message: 'Missing or invalid token', retryable: false }
    });
  }
  next();
}

// POST /v1/voice-turn
app.post('/v1/voice-turn', requireAuth, upload.single('audio'), async (req, res) => {
  const { session_id, client_turn_id, reply_voice } = req.body;

  if (!session_id || !client_turn_id) {
    return res.status(400).json({
      error: { code: 'SERVER_ERROR', message: 'Missing session_id or client_turn_id', retryable: false }
    });
  }

  // Simulate processing delay (800ms - 2s)
  const delay = 800 + Math.random() * 1200;
  await new Promise(r => setTimeout(r, delay));

  // Pick random transcript + response
  const idx = Math.floor(Math.random() * FAKE_TRANSCRIPTS.length);
  const transcript = FAKE_TRANSCRIPTS[idx];
  const assistantText = FAKE_RESPONSES[idx];

  const turn = {
    turn_id: randomUUID(),
    client_turn_id,
    transcript,
    assistant_text: assistantText,
    assistant_audio_url: null, // no TTS in stub
    duration_ms: Math.round(delay),
    created_at: new Date().toISOString(),
  };

  // Store in history
  if (!history[session_id]) history[session_id] = [];
  history[session_id].push({
    turn_id: turn.turn_id,
    user_transcript: transcript,
    assistant_text: assistantText,
    assistant_audio_url: null,
    created_at: turn.created_at,
  });

  console.log(`[voice-turn] session=${session_id} transcript="${transcript}"`);
  res.json(turn);
});

// GET /v1/history
app.get('/v1/history', requireAuth, (req, res) => {
  const { session_id } = req.query;
  if (!session_id) {
    return res.status(400).json({
      error: { code: 'SERVER_ERROR', message: 'Missing session_id', retryable: false }
    });
  }
  res.json({ items: history[session_id] || [] });
});

// Health check
app.get('/health', (req, res) => res.json({ status: 'ok' }));

const PORT = process.env.PORT || 8080;
app.listen(PORT, () => {
  console.log(`OpenClaw stub server running on http://localhost:${PORT}`);
  console.log(`  POST /v1/voice-turn   — accepts multipart/form-data`);
  console.log(`  GET  /v1/history      — returns session turn history`);
  console.log(`  GET  /health          — health check`);
  console.log(`\nAccepts any non-empty Bearer token.`);
});
