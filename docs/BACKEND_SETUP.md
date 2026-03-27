# Backend Setup Guide

## Quick Start

1. **Install dependencies:**
```bash
cd backend
pip install -r requirements.txt
```

2. **Set up Firebase credentials:**
   
   Download service account JSON from Firebase Console:
   - Go to Firebase Console → Project Settings → Service Accounts
   - Click "Generate new private key"
   - Save as `backend/firebase-credentials.json`
   - Add to `.gitignore` to keep it secure
   
   Or set environment variable:
   ```bash
   export FIREBASE_CREDENTIALS_PATH=/path/to/firebase-credentials.json
   ```

3. **Environment variables:**
   
   The backend reads AI API keys from the root `.env` file automatically.
   Ensure your root `.env` (same as Flutter) has:
   ```env
   OPENAI_API_KEY=your_key_here
   GROQ_API_KEY=your_key_here
   ```
   
   Optionally create `backend/.env` for backend-specific settings:
   ```env
   FIREBASE_CREDENTIALS_PATH=firebase-credentials.json
   DEFAULT_MODE=game
   ALLOWED_ORIGINS=http://localhost:3000,http://localhost:8080
   ```

4. **Seed demo data:**
```bash
python app/db/seed_demo.py
```

5. **Start server:**
```bash
uvicorn app.main:app --reload --port 8000
```

6. **View API docs:**
Open http://localhost:8000/docs

## Generate OpenAPI Spec

```bash
python generate_openapi.py
```

This creates `docs/openapi.yaml` with the full API specification.

## Firestore Collections

The backend uses Firestore (no migrations needed):
- `users` - User accounts with risk profiles
- `goals` - Investment goals
- `portfolios` - User portfolios (game/live mode)
- `assets` - Investment assets (funds, bonds, ETFs)
- `nav_history` - Historical NAV data
- `trades` - Trade records (simulated or live)
- `rebalance_events` - Portfolio rebalancing history
- `insights` - LLM-generated portfolio insights

## API Endpoints

### Auth
- `POST /api/v1/auth/login` - Login
- `POST /api/v1/auth/magic-link` - Send magic link

### Risk Profiling
- `POST /api/v1/risk/profile` - Create risk profile (LLM)

### Portfolio
- `POST /api/v1/portfolio/construct` - Construct AI portfolio

### Market Data
- `GET /api/v1/market/navs` - Get NAV history
- `GET /api/v1/market/price` - Get latest price

### Simulation (Game Mode)
- `POST /api/v1/simulate/trade` - Execute simulated trade

### Partner (Live Mode)
- `POST /api/v1/partner/execute` - Execute live trade (stub)

### Rebalance
- `POST /api/v1/rebalance` - Rebalance portfolio

### Insights
- `GET /api/v1/insights/portfolio` - Get portfolio insights (LLM)

### Toggle (Dev)
- `POST /api/v1/toggle/mode` - Toggle game/live mode

## Mode System

The backend supports two modes:
- **Game Mode**: Uses `/simulate/*` endpoints with mock NAVs
- **Live Mode**: Uses `/partner/*` endpoints with real partner APIs

Mode is controlled by:
1. `DEFAULT_MODE` environment variable
2. `/api/v1/toggle/mode` endpoint (dev only)

## Mock NAV Generator

The `MockNAVGenerator` creates deterministic NAV history using seed-based random walks. This ensures:
- Reproducible demos
- Consistent test data
- No external dependencies for Game Mode

Seed is calculated as `hash(asset_id)`, so same asset always generates same history.

