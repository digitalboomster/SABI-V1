# Project Pollinate Backend

FastAPI backend for Savvy Bee Invest - AI Robo-Advisor with Game Mode simulation.

## Setup

1. Install dependencies:
```bash
pip install -r requirements.txt
```

2. **Firebase Credentials Setup:**
   
   Option A: Download service account JSON from Firebase Console:
   - Go to Firebase Console → Project Settings → Service Accounts
   - Generate new private key
   - Save as `backend/firebase-credentials.json` (add to `.gitignore`)
   
   Option B: Use environment variable:
   ```bash
   export FIREBASE_CREDENTIALS_PATH=/path/to/firebase-credentials.json
   ```

3. **Environment Variables:**
   
   The backend automatically reads AI API keys from the root `.env` file (same as Flutter app).
   Ensure your root `.env` has:
   ```env
   OPENAI_API_KEY=your_key_here
   ```
   
   Optionally create `backend/.env` for backend-specific settings:
   ```env
   FIREBASE_CREDENTIALS_PATH=firebase-credentials.json
   DEFAULT_MODE=game
   ALLOWED_ORIGINS=http://localhost:3000,http://localhost:8080
   ```

4. Seed demo data:
```bash
python app/db/seed_demo.py
```

5. Start server:
```bash
uvicorn app.main:app --reload --port 8000
```

API docs available at: http://localhost:8000/docs

## Architecture

- **Database**: Firestore (Firebase Admin SDK)
- **Game Mode**: `/api/v1/simulate/*` - Mock trading with deterministic NAVs
- **Live Mode**: `/api/v1/partner/*` - Real partner API integration (stubs in MVP)

## Firestore Collections

The backend uses the following Firestore collections:
- `users` - User accounts with risk profiles
- `goals` - Investment goals
- `portfolios` - User portfolios (game/live mode)
- `assets` - Investment assets (funds, bonds, ETFs)
- `nav_history` - Historical NAV data
- `trades` - Trade records (simulated or live)
- `rebalance_events` - Portfolio rebalancing history
- `insights` - LLM-generated portfolio insights

## Mode Toggle

Toggle between game/live mode via environment variable `DEFAULT_MODE` or API endpoint `/api/v1/toggle/mode`.

