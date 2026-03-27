# Savvy Bee Invest - Functional Roadmap
## From UI Prototype → Functional System

---

## 🎯 CURRENT STATE ASSESSMENT

### ✅ What's Working
- **UI/UX Design**: Modern, consistent design system (Goals section as standard)
- **Screen Structure**: Most screens exist with proper layouts
- **Core Services**: Services exist but need integration
- **API Setup**: Alpha Vantage, Groq, Gemini APIs configured

### ❌ Critical Gaps
1. **111 TODOs** across 26 files - buttons/navigation don't work
2. **Dead Ends**: Screens exist but don't navigate properly
3. **Mock Data**: Charts and graphs show placeholder data
4. **No End-to-End Flow**: Can't complete full user journey
5. **Missing Integration**: Services exist but aren't wired to UI

---

## 🚀 APPROACH: Build Complete User Flows

### Philosophy
**Input → Process → Output**
Every screen must:
- Accept user input (forms, selections, actions)
- Process through services (AI, calculations, API calls)
- Display real output (data, insights, results)
- Navigate to next logical step

### Strategy
1. **Fix Core User Journey First** (Onboarding → Risk → Portfolio → Dashboard)
2. **Wire All Navigation** (No dead ends)
3. **Replace Mock Data** (Real API/service calls)
4. **Complete Missing Screens** (Create functional pages)
5. **Add Real Data Flow** (Input → Process → Output)

---

## 📋 PRIORITY 1: CORE USER JOURNEY (MVP)

### Flow 1: Complete Onboarding → Portfolio Creation
**Goal**: User can sign up → risk profile → create portfolio → see dashboard

#### Step 1: Sign Up/Sign In ✅ (Done)
- **Status**: UI complete, navigation working
- **Action**: Already functional

#### Step 2: Onboarding Flow
**Screens to Fix:**
1. **Name Input** → **Residence** → **Password** → **Email Confirmation**
   - ✅ Screens exist
   - ❌ Need to ensure data persistence and navigation chain
   - **Action**: Wire up navigation flow, save to Firestore

2. **Starting Capital Screen** ✅
   - ✅ UI complete
   - ✅ Virtual wallet initialization works
   - **Action**: Verify navigation to next screen

3. **Completion Screen** → **Dashboard**
   - ✅ Screen exists
   - **Action**: Ensure proper navigation to MainNavigation

#### Step 3: Risk Profiling ✅ (Partial)
- ✅ **Risk Profiling Chat Screen** exists and works
- ✅ AI service integrated
- **Action**: Verify it saves risk profile and navigates correctly

#### Step 4: Portfolio Builder ✅ (Partial)
- ✅ Screen exists
- ✅ Service exists
- ❌ **Issue**: Need to verify it creates actual portfolio in Firestore
- ❌ **Issue**: Need navigation to portfolio screen after creation
- **Action**: 
  - Wire portfolio creation to Firestore
  - Add success flow to Portfolio screen
  - Show real portfolio data

#### Step 5: Dashboard (Post-Portfolio)
- ✅ Screen exists with good UI
- ❌ **Issues**: 
  - KPI cards use mock data
  - Portfolio health score may not calculate
  - Charts show placeholder data
- **Action**:
  - Connect real portfolio data
  - Use real API data for charts
  - Calculate real health scores

---

## 📋 PRIORITY 2: TRADING & TRANSACTIONS

### Flow 2: Buy/Sell Assets
**Goal**: User can discover → buy → see in portfolio → track performance

#### Missing/Incomplete:
1. **Trading Screen** ✅
   - ✅ UI complete
   - ✅ Integration with trading service
   - ❌ **Issue**: Need to verify trade execution works
   - **Action**: Test full trade flow, update wallet, update portfolio

2. **Transaction History** ✅
   - ✅ Screen exists
   - **Action**: Connect to real transaction data
   - **Action**: Display actual trades

3. **Asset Details** ✅
   - ✅ Screen exists
   - ❌ **Issue**: May use mock data
   - **Action**: Use real Alpha Vantage API data
   - **Action**: Show real-time quotes

---

## 📋 PRIORITY 3: PORTFOLIO MANAGEMENT

### Flow 3: Portfolio Operations
**Goal**: User can view → rebalance → explain → optimize portfolio

#### Screens to Complete:
1. **Portfolio Screen** ✅ (Mostly Done)
   - ✅ UI complete with Goals pattern
   - ❌ **Issues**:
     - "Add Funds" button → **TODO** (Create Add Funds screen)
     - "Withdraw" button → **TODO** (Create Withdraw screen)
     - "Rebalance Portfolio" button → **TODO** (Wire to Rebalance Center)
   - **Action**: Create missing screens, wire navigation

2. **Rebalance Center** ✅
   - ✅ Screen exists
   - **Action**: Wire auto-rebalancing service
   - **Action**: Show drift calculations
   - **Action**: Allow user to execute rebalancing

3. **Explain Portfolio** ✅
   - ✅ Screen exists
   - ✅ AI service integrated
   - **Action**: Verify it loads real portfolio data

4. **Analytics Dashboard** ✅
   - ✅ Screen exists
   - ✅ Service exists
   - **Action**: Connect real portfolio data
   - **Action**: Calculate real metrics (Sharpe, Sortino, etc.)

---

## 📋 PRIORITY 4: DISCOVERY & MARKETPLACE

### Flow 4: Explore → Invest
**Goal**: User can browse assets → view details → invest

#### Screens to Fix:
1. **Discovery Screen** ✅
   - ✅ UI updated
   - ❌ **Issue**: Search may not work with real data
   - **Action**: Connect to Alpha Vantage for real asset search
   - **Action**: Wire "Mock Portfolio Generator" to actual service

2. **Marketplace Screen** ✅
   - ✅ Screen exists
   - **Action**: Display real partner funds
   - **Action**: Wire "Invest" buttons to trading flow

3. **Nigerian Stocks** ✅
   - ✅ Screen exists
   - **Action**: Load real NGX data (or mock with realistic data)

---

## 📋 PRIORITY 5: GOALS & INSIGHTS

### Flow 5: Goal Setting → Tracking → Insights
**Goal**: User can create goal → track progress → get AI insights

#### Screens to Fix:
1. **Goals Screen** ✅
   - ✅ UI is the standard (perfect!)
   - **Action**: Connect goal creation to repository
   - **Action**: Display real goals (not just empty state)
   - **Action**: Calculate real progress

2. **Create Goal** ✅
   - ✅ UI complete
   - **Action**: Save goal to Firestore
   - **Action**: Calculate AI contribution plan
   - **Action**: Navigate back to Goals screen

3. **Insights Screen** ✅
   - ✅ UI complete
   - **Action**: Connect to real insights provider
   - **Action**: Generate real AI insights based on portfolio

---

## 📋 PRIORITY 6: MISSING SCREENS

### Screens to Create:
1. **Add Funds Screen** ❌
   - **Purpose**: Allow user to add virtual capital
   - **Flow**: Amount input → Confirm → Update wallet
   - **Action**: Create screen matching Goals pattern

2. **Withdraw Screen** ❌
   - **Purpose**: Allow user to withdraw virtual capital
   - **Flow**: Amount input → Confirm → Update wallet
   - **Action**: Create screen matching Goals pattern

3. **Settings Screen** ✅ (Exists but may need updates)
   - **Action**: Verify all settings work
   - **Action**: Add dark mode toggle if missing

4. **Notifications Screen** ✅ (Exists)
   - **Action**: Display real notifications
   - **Action**: Connect to notification service

---

## 🔧 TECHNICAL TASKS

### Data Integration
1. **Replace Mock Data**
   - [ ] Portfolio charts → Real performance data
   - [ ] Market Lab → Real Alpha Vantage quotes
   - [ ] Asset prices → Real-time API data
   - [ ] KPI metrics → Calculated from real portfolio

2. **Service Wiring**
   - [ ] Portfolio Service → Firestore writes/reads
   - [ ] Trading Service → Wallet updates + Transaction logs
   - [ ] Goal Service → Progress calculations
   - [ ] Health Score Service → Real-time calculations
   - [ ] Tax Service → Real calculations

3. **API Integration**
   - [ ] Alpha Vantage → Real stock quotes
   - [ ] Groq/Gemini → Real AI responses
   - [ ] Market data → Real historical prices

### Navigation Fixes
1. **Wire All Buttons**
   - [ ] "Add Funds" → Add Funds Screen
   - [ ] "Withdraw" → Withdraw Screen  
   - [ ] "Rebalance" → Rebalance Center
   - [ ] "Review Tax Playbook" → Tax Detail Screen (create if needed)
   - [ ] "Explore Now" (Discovery) → Real asset list
   - [ ] All card taps → Proper navigation

2. **Remove Dead Ends**
   - [ ] Every screen should navigate somewhere
   - [ ] Back buttons should work
   - [ ] Success states should navigate forward

---

## 📊 IMPLEMENTATION PLAN

### Phase 1: Critical Path (Week 1)
**Goal**: Complete end-to-end user journey

1. **Day 1-2: Navigation & Missing Screens**
   - Create Add Funds screen
   - Create Withdraw screen
   - Wire all navigation buttons
   - Test full flow: Sign up → Risk → Portfolio → Dashboard

2. **Day 3-4: Data Integration**
   - Connect Portfolio Service to Firestore
   - Wire Trading Service to update portfolio
   - Replace mock data in dashboard charts
   - Connect real market data to Discovery

3. **Day 5-7: Polish & Testing**
   - Test complete user flows
   - Fix any dead ends
   - Ensure data persistence
   - Verify all buttons work

### Phase 2: Features (Week 2)
**Goal**: Make features functional

1. **Goal Tracking**
   - Wire goal creation
   - Calculate progress
   - Display in Goals screen

2. **Rebalancing**
   - Wire auto-rebalancing service
   - Show drift calculations
   - Allow execution

3. **Insights & Analytics**
   - Generate real AI insights
   - Calculate real analytics metrics
   - Display in charts

### Phase 3: Enhancement (Week 3)
**Goal**: Add remaining features

1. **Marketplace**
   - Display partner funds
   - Wire investment flow

2. **Transaction History**
   - Display real transactions
   - Filter and search

3. **Stress Testing**
   - Wire stress test service
   - Show scenarios

---

## 🎯 SUCCESS CRITERIA

### MVP Complete When:
- ✅ User can sign up and complete onboarding
- ✅ User can complete risk profiling
- ✅ User can create a portfolio
- ✅ User can buy/sell assets
- ✅ User can track portfolio performance (real data)
- ✅ User can create goals and track progress
- ✅ User can see AI insights
- ✅ All buttons navigate correctly
- ✅ No dead ends
- ✅ Data persists between sessions
- ✅ Charts show real data (not placeholders)

### Functional System Checklist:
- [ ] Input: All forms accept and validate input
- [ ] Process: Services process data correctly
- [ ] Output: Screens display real results
- [ ] Navigation: Every button works
- [ ] Data: Real API/service integration
- [ ] Persistence: Data saves to Firestore
- [ ] State: UI updates reflect data changes

---

## 🛠 IMMEDIATE NEXT STEPS

1. **Audit All Navigation**
   - List every button/CTA in app
   - Identify missing routes
   - Create missing screens

2. **Create Missing Screens**
   - Add Funds screen
   - Withdraw screen
   - Tax Detail screen (if needed)
   - Other missing pages

3. **Wire Navigation**
   - Replace all TODOs with real navigation
   - Test each flow end-to-end
   - Ensure back buttons work

4. **Data Integration**
   - Connect real portfolio data
   - Replace mock charts
   - Use real API calls
   - Calculate real metrics

5. **Testing**
   - Test complete user journey
   - Verify data persistence
   - Check all buttons work
   - Ensure no crashes

---

## 📝 NOTES

- **Design Standard**: Goals section is the visual standard - apply everywhere
- **Consistent UI**: All screens should match Goals pattern (cards, spacing, colors)
- **Real Data**: No placeholders - use real services or realistic mock data
- **Functional**: Every screen must have input → process → output
- **No Dead Ends**: Every action should lead somewhere or complete a task

