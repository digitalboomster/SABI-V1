"""
Seed script for demo data
Creates demo assets, NAV history, user, portfolio, and sample trades in Firestore
"""
from datetime import datetime, timedelta
from app.firebase import initialize_firebase
from app.services.firestore_service import (
    firestore_service,
    asset_service,
    nav_history_service,
    user_service,
    portfolio_service,
    trade_service
)
from app.services.mock_nav_generator import MockNAVGenerator


def seed_assets():
    """Seed demo assets (Nigerian funds + global ETF proxies)"""
    assets = [
        {
            "id": "asset_equity_ngx_1",
            "data": {
                "ticker": "NGX_EQUITY_1",
                "name": "Nigerian Equity Fund A",
                "asset_type": "fund",
                "source": "mock",
                "shariah": False
            }
        },
        {
            "id": "asset_equity_ngx_2",
            "data": {
                "ticker": "NGX_EQUITY_2",
                "name": "Nigerian Equity Fund B",
                "asset_type": "fund",
                "source": "mock",
                "shariah": False
            }
        },
        {
            "id": "asset_bond_fgn_1",
            "data": {
                "ticker": "FGN_BOND_2025",
                "name": "FGN Bond 2025",
                "asset_type": "bond",
                "source": "mock",
                "shariah": False
            }
        },
        {
            "id": "asset_bond_fgn_2",
            "data": {
                "ticker": "FGN_BOND_2030",
                "name": "FGN Bond 2030",
                "asset_type": "bond",
                "source": "mock",
                "shariah": False
            }
        },
        {
            "id": "asset_mm_1",
            "data": {
                "ticker": "MM_FUND_1",
                "name": "Money Market Fund A",
                "asset_type": "fund",
                "source": "mock",
                "shariah": False
            }
        },
        {
            "id": "asset_etf_sp500",
            "data": {
                "ticker": "SPY",
                "name": "S&P 500 ETF Proxy",
                "asset_type": "etf",
                "source": "mock",
                "shariah": False
            }
        },
        {
            "id": "asset_etf_global",
            "data": {
                "ticker": "VT",
                "name": "Global Stock ETF Proxy",
                "asset_type": "etf",
                "source": "mock",
                "shariah": False
            }
        },
    ]
    
    # Batch create assets
    firestore_service.batch_create("assets", assets)
    print(f"✅ Seeded {len(assets)} assets")


def seed_nav_history():
    """Generate deterministic NAV history for all assets"""
    nav_generator = MockNAVGenerator()
    
    # Get all assets from Firestore
    all_assets = asset_service.get_all_assets()
    
    # Generate 90 days of history
    end_date = datetime.now()
    start_date = end_date - timedelta(days=90)
    
    # Collect all NAV entries for batch write
    nav_batch = []
    total_navs = 0
    
    for asset in all_assets:
        asset_id = asset["id"]
        seed = hash(asset_id)
        navs = nav_generator.generate_history(
            asset_id=asset_id,
            seed=seed,
            from_date=start_date,
            to_date=end_date,
            base_nav=100.0
        )
        
        for nav_data in navs:
            nav_id = f"nav_{asset_id}_{nav_data['date'].isoformat()}"
            nav_batch.append({
                "id": nav_id,
                "data": {
                    "asset_id": asset_id,
                    "date": nav_data['date'],
                    "nav": nav_data['nav'],
                    "source": nav_data.get('source', 'mock'),
                    "freshness_ts": nav_data.get('freshness_ts', nav_data['date'])
                }
            })
            total_navs += 1
            
            # Batch write in chunks of 500 (Firestore limit)
            if len(nav_batch) >= 500:
                firestore_service.batch_create("nav_history", nav_batch)
                nav_batch = []
    
    # Write remaining NAVs
    if nav_batch:
        firestore_service.batch_create("nav_history", nav_batch)
    
    print(f"✅ Seeded {total_navs} NAV history entries")


def seed_demo_user():
    """Create demo user with risk profile"""
    user_id = "demo_user_123"
    user_data = {
        "email": "demo@savvybee.com",
        "name": "Demo User",
        "risk_persona": "Moderate",
        "risk_score": 64,
        "created_at": datetime.now()
    }
    
    user_service.create_document("users", user_id, user_data)
    print("✅ Seeded demo user")
    return {"id": user_id, **user_data}


def seed_demo_portfolio(user_id: str):
    """Create demo portfolio for user"""
    portfolio_id = "portfolio_demo_123"
    portfolio_data = {
        "user_id": user_id,
        "name": "My Investment Portfolio",
        "mode": "game",
        "allocations": [
            {"asset_id": "asset_equity_ngx_1", "weight": 0.30},
            {"asset_id": "asset_equity_ngx_2", "weight": 0.30},
            {"asset_id": "asset_bond_fgn_1", "weight": 0.25},
            {"asset_id": "asset_mm_1", "weight": 0.15},
        ],
        "last_rebalanced_at": None,
        "created_at": datetime.now()
    }
    
    portfolio_service.create_document("portfolios", portfolio_id, portfolio_data)
    print("✅ Seeded demo portfolio")
    return {"id": portfolio_id, **portfolio_data}


def seed_demo_goal(user_id: str, portfolio_id: str):
    """Create demo goal"""
    goal_id = "goal_demo_123"
    goal_data = {
        "user_id": user_id,
        "name": "Home Purchase",
        "target_amount": 5000000.0,  # ₦5M
        "horizon_years": 5,
        "contributions_schedule": {"frequency": "monthly", "amount": 50000},
        "portfolio_id": portfolio_id,
        "created_at": datetime.now()
    }
    
    firestore_service.create_document("goals", goal_id, goal_data)
    print("✅ Seeded demo goal")
    return {"id": goal_id, **goal_data}


def seed_demo_trades(user_id: str, portfolio_id: str):
    """Create sample trades"""
    trades = [
        {
            "id": "trade_demo_1",
            "data": {
                "user_id": user_id,
                "portfolio_id": portfolio_id,
                "asset_id": "asset_equity_ngx_1",
                "action": "subscribe",
                "amount": 100000.0,  # ₦100k
                "units": 1000.0,
                "nav_at_trade": 100.0,
                "mode": "game",
                "status": "settled",
                "simulated_trade_id": "sim_trade_1",
                "created_at": datetime.now() - timedelta(days=30),
                "settled_at": datetime.now() - timedelta(days=29)
            }
        },
        {
            "id": "trade_demo_2",
            "data": {
                "user_id": user_id,
                "portfolio_id": portfolio_id,
                "asset_id": "asset_bond_fgn_1",
                "action": "subscribe",
                "amount": 50000.0,  # ₦50k
                "units": 500.0,
                "nav_at_trade": 100.0,
                "mode": "game",
                "status": "settled",
                "simulated_trade_id": "sim_trade_2",
                "created_at": datetime.now() - timedelta(days=15),
                "settled_at": datetime.now() - timedelta(days=14)
            }
        },
    ]
    
    # Batch create trades
    firestore_service.batch_create("trades", trades)
    print(f"✅ Seeded {len(trades)} demo trades")


def main():
    """Main seed function"""
    print("🌱 Starting Firestore seed...")
    
    # Initialize Firebase
    try:
        initialize_firebase()
        print("✅ Firebase initialized")
    except Exception as e:
        print(f"❌ Failed to initialize Firebase: {e}")
        print("   Make sure Firebase credentials are configured")
        return
    
    try:
        # Seed in order
        seed_assets()
        seed_nav_history()
        user = seed_demo_user()
        portfolio = seed_demo_portfolio(user["id"])
        seed_demo_goal(user["id"], portfolio["id"])
        seed_demo_trades(user["id"], portfolio["id"])
        
        print("\n✅ Firestore seeding complete!")
        print(f"   Demo user: {user['email']}")
        print(f"   Portfolio: {portfolio['id']}")
        
        # Count documents
        assets = asset_service.get_all_assets()
        navs = nav_history_service.query_collection("nav_history", limit=1000)
        print(f"   Assets: {len(assets)}")
        print(f"   NAV entries: {len(navs)}")
        
    except Exception as e:
        print(f"❌ Error seeding Firestore: {e}")
        import traceback
        traceback.print_exc()
        raise


if __name__ == "__main__":
    main()
