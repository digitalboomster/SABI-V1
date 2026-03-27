# Project Pollinate Reference Plan - Gap Analysis

## ✅ **IMPLEMENTED FEATURES**

### Core Infrastructure
- ✅ **ModeRouter** - Routes between Game Mode (`/simulate/*`) and Live Mode (`/partner/*`)
- ✅ **API Client** - Uses ModeRouter for endpoint routing
- ✅ **FastAPI Backend Structure** - All route files exist:
  - `routes_auth.py`
  - `routes_risk.py`
  - `routes_portfolio.py`
  - `routes_market.py`
  - `routes_simulate.py`
  - `routes_partner.py`
  - `routes_rebalance.py`
  - `routes_insights.py`
  - `routes_toggle.py`

### Frontend Pages (Implemented)
- ✅ **Dashboard** - Summary cards, portfolio chart, insights carousel
- ✅ **Portfolio Detail** - Allocation pie, holdings list, performance chart
- ✅ **Goals Screen** - Goal creation, progress tracking
- ✅ **Trading Screen** - Buy/sell interface
- ✅ **Settings Screen** - User preferences, demo mode
- ✅ **Asset Details** - Key statistics, news, charts
- ✅ **Mock Portfolio Generator** - Risk slider, goal selector, simulated performance
- ✅ **Review Mock Portfolio** - Portfolio review with projected growth
- ✅ **Saved Mock Portfolios** - Search, filter, portfolio list
- ✅ **Compare Mock Portfolios** - Side-by-side comparison
- ✅ **Nigerian Stocks** - Market data, top movers/losers, trending sectors

### Services & Models
- ✅ **VirtualWalletService** - Manages virtual capital
- ✅ **SimulatorPortfolioService** - Tracks positions and P/L
- ✅ **TradeExecutionService** - Executes trades with settlement delays
- ✅ **MockPortfolioService** - Generates and manages mock portfolios
- ✅ **Risk Profiling Service** - Calculates risk scores

---

## ❌ **MISSING FEATURES (From Reference Plan)**

### Critical Missing Pages

#### 1. **Onboarding Chat (LLM-Driven)** ❌
**Reference Plan Requirement:**
- Chat UI with system prompt to behave as risk profiler
- Save responses as structured answers
- Show Risk Persona Card after completion

**Current State:**
- Risk profiling exists but uses **traditional Q&A flow** (not LLM chat)
- File: `lib/features/risk_profiling/screens/risk_profiling_screen.dart`
- **Action Needed:** Convert to LLM-driven conversational flow

#### 2. **Explain Portfolio Page (LLM)** ❌
**Reference Plan Requirement:**
- Route: `/explain/:portfolio_id`
- Show 3-paragraph narrative + teachable moment + quiz question
- Components: NarrativeBlock, QuizWidget, CTA

**Current State:**
- XAI Dashboard exists (`lib/features/xai/screens/xai_dashboard_screen.dart`)
- But not matching the reference plan structure
- **Action Needed:** Create dedicated Explain Portfolio page matching spec

#### 3. **Rebalance Center Page** ❌
**Reference Plan Requirement:**
- Route: `/autorebalance`
- Toggle auto/manual, threshold slider, recent rebalance events
- Components: ToggleSwitch, ThresholdSlider, EventList

**Current State:**
- Rebalance routes exist in backend (`routes_rebalance.py`)
- No dedicated UI page
- **Action Needed:** Create RebalanceCenterPage

#### 4. **Marketplace Page (Dev Only)** ❌
**Reference Plan Requirement:**
- Route: `/marketplace`
- List of partner funds, mock metadata, connect button stubs
- Components: PartnerCard, ConnectButton, FilterSort

**Current State:**
- Not implemented
- **Action Needed:** Create MarketplacePage

#### 5. **Learn Page** ❌
**Reference Plan Requirement:**
- Route: `/learn`
- Short lessons and quizzes driven by teachable moments
- Components: LessonCard, ProgressTracker, QuizWidget

**Current State:**
- Not implemented
- **Action Needed:** Create LearnPage

### Missing UI Features

#### 6. **Settings Page - Mode Toggle** ❌
**Reference Plan Requirement:**
- Dev-only toggle to switch between Game Mode and Live Mode
- Should use ModeRouter to switch endpoints

**Current State:**
- Settings page exists but **missing mode toggle**
- **Action Needed:** Add Game/Live mode toggle to SettingsScreen

#### 7. **Trade Modal/Page - Settlement Flow** ❌
**Reference Plan Requirement:**
- Show pending/settled state flow
- Settlement preview with T+1 delays
- Components: SettlementPreview, Toasts/Status

**Current State:**
- Trading screen exists (`lib/features/portfolio/screens/trading_screen.dart`)
- But settlement flow UI not fully implemented
- **Action Needed:** Enhance trading screen with settlement status UI

### Missing Backend Features

#### 8. **Seed Scripts** ❌
**Reference Plan Requirement:**
- `backend/app/db/seed_demo.py`
- Populate assets, nav_history, demo user, demo portfolio, sample trades
- Deterministic NAV generator with seed = hash(user_id + demo_id)

**Current State:**
- Not implemented
- **Action Needed:** Create seed scripts

#### 9. **OpenAPI Spec Generation** ❌
**Reference Plan Requirement:**
- Generate `docs/openapi.yaml` programmatically
- Use FastAPI `app.openapi()` method

**Current State:**
- Not implemented
- **Action Needed:** Add OpenAPI generation endpoint/script

#### 10. **CI/CD Pipeline** ❌
**Reference Plan Requirement:**
- GitHub Actions pipeline:
  - Lint (python + dart)
  - Unit tests
  - Build Docker images
  - Deploy to staging

**Current State:**
- Not implemented
- **Action Needed:** Create `.github/workflows/ci.yml`

### Missing Navigation Updates

#### 11. **Bottom Nav Bar** ⚠️
**Reference Plan Requirement:**
- Dashboard → `/`
- Portfolio → `/portfolio`
- Trade → `/trade`
- Goals → `/goals`
- Learn → `/learn`

**Current State:**
- Bottom nav exists but uses:
  - HOME (Dashboard)
  - PORTFOLIO
  - GOALS
  - INSIGHTS (not Learn)
- **Action Needed:** Update nav to match reference plan (add Trade, change Insights to Learn)

---

## 🔧 **PARTIALLY IMPLEMENTED**

### Risk Profiling
- ✅ Service exists with AI integration
- ❌ Not LLM-driven chat (uses traditional Q&A)
- **Action:** Convert to conversational LLM flow

### Trade Execution
- ✅ Backend routes exist
- ✅ Frontend trading screen exists
- ⚠️ Settlement flow UI incomplete
- **Action:** Add settlement status indicators

### Portfolio Construction
- ✅ Portfolio builder screen exists
- ✅ Mock vs Live toggle exists
- ✅ Shariah filter exists
- ⚠️ But not fully integrated with ModeRouter
- **Action:** Ensure mode switching works end-to-end

---

## 📋 **IMPLEMENTATION PRIORITY**

### **URGENT (MVP Blockers)**
1. **Onboarding Chat (LLM)** - Core user flow
2. **Mode Toggle in Settings** - Required for demo
3. **Rebalance Center Page** - Core feature
4. **Seed Scripts** - Required for demo data

### **HIGH PRIORITY**
5. **Explain Portfolio Page** - Core XAI feature
6. **Trade Settlement Flow UI** - User experience
7. **Learn Page** - Educational content
8. **OpenAPI Spec** - API documentation

### **MEDIUM PRIORITY**
9. **Marketplace Page** - Dev/demo feature
10. **CI/CD Pipeline** - Deployment automation
11. **Navigation Updates** - Match reference plan exactly

---

## 🎯 **NEXT STEPS**

### Immediate Actions:
1. Convert Risk Profiling to LLM chat flow
2. Add Mode Toggle to Settings screen
3. Create Rebalance Center page
4. Create seed scripts for demo data
5. Update navigation to match reference plan

### Backend Tasks:
1. Verify all API routes match reference plan endpoints
2. Add OpenAPI generation
3. Create seed scripts
4. Add settlement job simulation

### Frontend Tasks:
1. Create missing pages (Learn, Marketplace, Rebalance Center, Explain Portfolio)
2. Enhance Trading screen with settlement flow
3. Update Settings with mode toggle
4. Update navigation structure

---

## 📊 **COMPLETION STATUS**

**Overall Progress: ~70%**

- ✅ Core Infrastructure: **90%**
- ✅ Backend Routes: **85%**
- ✅ Frontend Pages: **60%**
- ❌ Missing Pages: **5 critical pages**
- ❌ Seed Scripts: **0%**
- ❌ CI/CD: **0%**
- ❌ OpenAPI: **0%**

---

## 🔗 **REFERENCE PLAN COMPLIANCE**

| Feature | Reference Plan | Current State | Status |
|---------|---------------|---------------|--------|
| ModeRouter | ✅ Required | ✅ Implemented | ✅ |
| FastAPI Backend | ✅ Required | ✅ Implemented | ✅ |
| Onboarding Chat | ✅ Required | ❌ Traditional Q&A | ❌ |
| Explain Portfolio | ✅ Required | ⚠️ Partial (XAI exists) | ⚠️ |
| Rebalance Center | ✅ Required | ❌ Missing | ❌ |
| Marketplace | ✅ Required | ❌ Missing | ❌ |
| Learn Page | ✅ Required | ❌ Missing | ❌ |
| Mode Toggle | ✅ Required | ❌ Missing | ❌ |
| Seed Scripts | ✅ Required | ❌ Missing | ❌ |
| OpenAPI | ✅ Required | ❌ Missing | ❌ |
| CI/CD | ✅ Required | ❌ Missing | ❌ |

---

**Last Updated:** 2025-01-19
**Next Review:** After implementing urgent items

