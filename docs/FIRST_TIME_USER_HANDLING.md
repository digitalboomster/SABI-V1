# First-Time User Experience (FTUE) & Data Isolation
## Preventing Pre-Populated/Demo Data for New Users

---

## 🎯 THE PROBLEM

**Terminology:**
- **Seeded/Demo Data**: Pre-populated data shown to users
- **First-Time User Experience (FTUE)**: The initial experience when a user logs in
- **Data Isolation**: Ensuring users only see their own data

**Current Issues:**
1. New users see `₦100,000` default starting capital even before creating a wallet
2. Default values appear in dashboard metrics
3. Wallet is auto-created with default capital on first access
4. No clear distinction between "no data" and "has data"

---

## ✅ SOLUTION: User-State-Driven UI

### Strategy:
1. **Never show default values** - Only show real user data
2. **Check user state first** - Verify user has actual data before displaying
3. **Empty states for everything** - Show proper empty states, not defaults
4. **Only create wallet on demand** - Don't auto-create during data reads

---

## 🔧 IMPLEMENTATION

### 1. User State Detection
Check if user has:
- ✅ Completed onboarding
- ✅ Created wallet
- ✅ Created portfolio
- ✅ Has any transactions

### 2. Empty State Hierarchy
```
No Onboarding → Show onboarding CTA
Has Onboarding, No Portfolio → Show portfolio creation CTA  
Has Portfolio → Show real portfolio data
```

### 3. Wallet Creation Strategy
- **Don't auto-create** wallet on `getOrCreateWallet()` for dashboard reads
- **Only create** wallet when user explicitly sets starting capital
- **Return null** if wallet doesn't exist (instead of creating default)

### 4. Dashboard Display Logic
- **If portfolio exists**: Show portfolio data
- **If wallet exists but no portfolio**: Show wallet balance, hide portfolio metrics
- **If neither exists**: Show empty state with CTAs

---

## 📋 CODE CHANGES NEEDED

### A. Virtual Wallet Service
- Add `hasWallet()` method to check existence without creating
- Modify `getOrCreateWallet()` to require explicit creation flag
- Return `null` when wallet doesn't exist (don't auto-create)

### B. Dashboard Screen
- Remove all default values from display
- Check `hasWallet()` before showing wallet data
- Show "₦0.00" or empty state instead of default ₦100,000
- Only display real metrics when data exists

### C. Onboarding Service
- Track first login timestamp
- Check if user has any data (wallet, portfolio, transactions)
- Provide `isFirstTimeUser()` method

### D. Cache Scoping
- Ensure all cache keys include `userId`
- Clear cache on user logout
- Prevent cache bleed between users

---

## 🎨 UI CHANGES

### Dashboard Hero Section
**Before:**
```
Total wealth: ₦100,000 (default)
```

**After (New User):**
```
Total wealth: ₦0.00
"Complete your risk profile to get started"
```

### KPI Cards
**Before:**
```
Current Value: ₦100,000 (default)
Profit/Loss: ₦0.00
```

**After (New User):**
```
[Empty state card]
"Create your first portfolio to see metrics"
```

---

## 🔐 SECURITY CONSIDERATIONS

1. **User Data Isolation**
   - Always scope queries by `userId`
   - Never show aggregate data unless explicitly user's own
   - Clear local cache on logout

2. **Cache Management**
   - User-specific cache keys: `wallet_${userId}`
   - Clear cache on user switch
   - Don't cache demo/seed data

3. **Default Values**
   - Never persist defaults to database
   - Use UI placeholders, not data defaults
   - Show "—" or empty states instead of defaults

---

## 📊 STATE FLOW

```
New User Login
    ↓
Check Onboarding Status
    ↓
┌─────────────────────────┐
│ Has Risk Profile?       │
│  ├─ No → Show empty     │
│  └─ Yes → Continue      │
└─────────────────────────┘
    ↓
┌─────────────────────────┐
│ Has Portfolio?          │
│  ├─ No → Show empty     │
│  └─ Yes → Show data     │
└─────────────────────────┘
    ↓
┌─────────────────────────┐
│ Has Wallet?             │
│  ├─ No → Show ₦0.00     │
│  └─ Yes → Show balance  │
└─────────────────────────┘
```

---

## 🚀 NEXT STEPS

1. Update `VirtualWalletService` to not auto-create wallets
2. Update dashboard to check data existence before display
3. Remove all default values from UI (show empty states)
4. Add `isFirstTimeUser()` method to onboarding service
5. Test with fresh user account to verify empty states

