# 📋 What's Left To Do

**Last Updated:** January 23, 2026

---

## 🎯 HIGH PRIORITY (Integration Tasks)

### 1. Demo Mode Integration ⚠️ **NEEDS INTEGRATION**
**Status:** Code complete, needs UI integration

**Tasks:**
- [ ] Add "Demo Mode" option to Settings screen
- [ ] Add navigation from Settings → Demo Mode screen
- [ ] Implement scenario data loading on app initialization (when demo mode enabled)
- [ ] Test scenario switching
- [ ] Test time travel functionality
- [ ] Verify scenario data loads correctly into portfolio/goals/savings

**Files to Modify:**
- `lib/features/settings/screens/settings_screen.dart`
- `lib/main.dart` (app initialization logic)

**Estimated Time:** 2-3 hours

---

### 2. Enhanced Predictive Alerts Integration ⚠️ **NEEDS INTEGRATION**
**Status:** Service complete, needs UI integration

**Tasks:**
- [ ] Integrate `EnhancedPredictiveAlertsService` into Insights screen
- [ ] Add periodic alert generation (hourly/daily background task)
- [ ] Display alerts with priority indicators (High/Medium/Low)
- [ ] Add alert detail view
- [ ] Add "Dismiss" functionality
- [ ] Test 7-day forecast accuracy

**Files to Modify:**
- `lib/features/insights/screens/insights_screen.dart`
- `lib/features/insights/screens/predictive_insights_screen.dart` (enhance existing)

**Estimated Time:** 3-4 hours

---

### 3. Tax Optimization Dashboard Integration ⚠️ **NEEDS TESTING**
**Status:** Code complete, needs testing and verification

**Tasks:**
- [ ] Verify tax calculations with test cases
- [ ] Test tax-loss harvesting recommendations
- [ ] Verify integration with portfolio service
- [ ] Test tax-efficient rebalancing suggestions
- [ ] Verify dashboard displays correctly
- [ ] Add navigation links from Dashboard/Portfolio screens

**Files to Verify:**
- `lib/features/tax_optimization/screens/tax_optimization_dashboard.dart`
- `lib/features/tax_optimization/services/tax_optimization_service.dart`
- `lib/features/tax_optimization/services/tax_loss_harvesting_service.dart`

**Estimated Time:** 2-3 hours

---

## 🟡 MEDIUM PRIORITY (Feature Completion)

### 4. Partner Marketplace Completion ⚠️ **40% COMPLETE**
**Status:** Architecture exists, full integration incomplete

**What Exists:**
- ✅ Marketplace screen UI
- ✅ Partner fund models
- ✅ Backend routes

**What's Missing:**
- [ ] Secure API onboarding for partners (Cordros, Alpha Morgan, ARM, etc.)
- [ ] Real-time holdings sync service
- [ ] Unified dashboard showing holdings across all partners
- [ ] Partner transparency metrics (fees, yields, performance comparison)
- [ ] Partner comparison features
- [ ] API client implementation for each partner
- [ ] Error handling for API failures
- [ ] Rate limiting and retry logic

**Files to Create/Modify:**
- `lib/features/marketplace/services/partner_api_service.dart` (new)
- `lib/features/marketplace/services/holdings_sync_service.dart` (new)
- `lib/features/marketplace/screens/unified_holdings_screen.dart` (new)
- `lib/features/marketplace/services/partner_metrics_service.dart` (new)
- `lib/features/marketplace/screens/marketplace_screen.dart` (enhance)

**Estimated Time:** 3-4 days

---

### 5. Social & Collaborative Investing ❌ **NOT IMPLEMENTED**
**Status:** Not started

**Features Needed:**
- [ ] Leaderboards (ROI-based, anonymized)
- [ ] Group investing pools
- [ ] AI "Trend Mirror" (similar profiles investing)
- [ ] Community features
- [ ] Social sharing (optional)

**Estimated Time:** 1-2 weeks

---

## 🟢 LOW PRIORITY (Enhancements)

### 6. SavvyDollar & GoldNest Full Integration ⚠️ **PARTIAL**
**Status:** UI exists, APIs missing

**Tasks:**
- [ ] Integrate FX provider API for SavvyDollar (real-time USD/NGN rates)
- [ ] Integrate gold price API for GoldNest (real-time gold prices)
- [ ] Implement NGN ↔ USD conversion
- [ ] Implement fractional gold purchase/sale
- [ ] Add historical charts (1W, 1M, 1Y, Max)
- [ ] Add transaction execution

**Files to Modify:**
- `lib/features/savings/products/savvydollar/savvydollar_service.dart`
- `lib/features/savings/products/goldnest/goldnest_service.dart`

**Estimated Time:** 2-3 days

---

### 7. Challenge Save Gamification ⚠️ **PARTIAL**
**Status:** UI exists, logic missing

**Tasks:**
- [ ] Implement streak engine
- [ ] Add badge system
- [ ] Implement reward logic
- [ ] Add achievement tracking
- [ ] Create celebration animations

**Files to Modify:**
- `lib/features/savings/products/challenge/challenge_service.dart`

**Estimated Time:** 1-2 days

---

### 8. Group Goals Full Collaboration ⚠️ **PARTIAL**
**Status:** Basic structure exists

**Tasks:**
- [ ] Complete member invitation system
- [ ] Add group chat integration
- [ ] Implement leaderboards (optional, anonymized)
- [ ] Add contribution reminders
- [ ] Add group progress notifications

**Files to Modify:**
- `lib/features/savings/products/group_goals/group_goal_service.dart`
- `lib/features/savings/services/group_goal_notification_service.dart`

**Estimated Time:** 2-3 days

---

### 9. Mudarabah Profit Calculation ⚠️ **PARTIAL**
**Status:** UI exists, calculation missing

**Tasks:**
- [ ] Implement profit calculation engine
- [ ] Add monthly profit distribution
- [ ] Implement pro-rata distribution logic
- [ ] Add profit reporting

**Files to Modify:**
- `lib/features/savings/products/mudarabah/mudarabah_service.dart`

**Estimated Time:** 1-2 days

---

### 10. Emotional Motivation Enhancements ⚠️ **PARTIAL**
**Status:** Basic motivation exists

**Tasks:**
- [ ] AI-generated "future moment" messages
- [ ] Visual progress celebrations
- [ ] Future-self narratives
- [ ] Enhanced goal storytelling

**Estimated Time:** 2-3 days

---

## 🔧 TECHNICAL DEBT & FIXES

### 11. Code TODOs Found
**Location:** Various files

**TODOs to Address:**
- [ ] `lib/features/savings/screens/savings_home_screen.dart` - Filter data based on time selection
- [ ] `lib/features/savings/services/group_goal_notification_service.dart` - Integrate push notifications
- [ ] `lib/features/savings/products/group_goals/group_goal_service.dart` - Send invitation implementation
- [ ] `lib/features/savings/screens/goal_pot_detail_screen.dart` - Service integration for deposit/schedule

**Estimated Time:** 1-2 days

---

### 12. Testing & Verification
**Status:** Needs comprehensive testing

**Tasks:**
- [ ] Unit tests for new services (Tax, Demo, Predictive Alerts)
- [ ] Integration tests for demo mode
- [ ] Tax calculation verification tests
- [ ] Predictive alert accuracy tests
- [ ] End-to-end user flow tests
- [ ] Performance testing

**Estimated Time:** 3-5 days

---

## 📊 PRIORITY SUMMARY

### Immediate (This Week)
1. ✅ Demo Mode Integration (2-3 hours)
2. ✅ Enhanced Predictive Alerts Integration (3-4 hours)
3. ✅ Tax Optimization Testing (2-3 hours)

**Total:** ~1 day

### Short-Term (Next 2 Weeks)
4. Partner Marketplace Completion (3-4 days)
5. SavvyDollar & GoldNest APIs (2-3 days)
6. Code TODOs cleanup (1-2 days)

**Total:** ~1.5 weeks

### Medium-Term (Next Month)
7. Challenge Save Gamification (1-2 days)
8. Group Goals Collaboration (2-3 days)
9. Mudarabah Profit Calculation (1-2 days)
10. Testing & Verification (3-5 days)

**Total:** ~2 weeks

### Long-Term (Future)
11. Social & Collaborative Investing (1-2 weeks)
12. Emotional Motivation Enhancements (2-3 days)

---

## ✅ COMPLETION STATUS

| Category | Status | Completion |
|----------|--------|------------|
| **Core Features** | ✅ Complete | 100% |
| **Tax Optimization** | ✅ Complete | 100% |
| **Demo Mode** | ⚠️ Needs Integration | 90% |
| **Predictive Alerts** | ⚠️ Needs Integration | 90% |
| **Advanced Analytics** | ✅ Complete | 100% |
| **Partner Marketplace** | ⚠️ Partial | 40% |
| **Savings Products** | ⚠️ Partial | 85% |
| **Social Features** | ❌ Not Started | 0% |

**Overall Project Completion: ~83%** ✅

---

## 🎯 RECOMMENDED NEXT STEPS

### This Week (High Priority)
1. **Integrate Demo Mode** - Essential for presentations
2. **Integrate Predictive Alerts** - Core feature for user engagement
3. **Test Tax Optimization** - Verify calculations work correctly

### Next Week (Medium Priority)
4. **Complete Partner Marketplace** - Core differentiator
5. **Fix Code TODOs** - Clean up technical debt

### Following Weeks
6. **Complete Savings Products** - Finish partial implementations
7. **Testing & QA** - Comprehensive testing
8. **Documentation** - User guides and API docs

---

*Remaining Tasks v1.0*
