"""
Market Data Service - NAVs and price fetching
"""
from datetime import datetime, timedelta
from typing import List, Dict, Optional
from app.services.mock_nav_generator import MockNAVGenerator
from app.services.firestore_service import nav_history_service
from app.core.config import settings


class MarketDataService:
    """Service for fetching market data (mock or real)"""
    
    def __init__(self):
        self.mock_generator = MockNAVGenerator()
        self.mode = settings.DEFAULT_MODE
    
    async def get_nav_history(
        self, 
        asset_id: str, 
        from_date: datetime, 
        to_date: datetime
    ) -> List[Dict]:
        """
        Get NAV history for an asset
        Returns: [{date, nav, source, freshness_ts}]
        """
        # First try to get from Firestore
        stored_navs = nav_history_service.get_asset_nav_history(asset_id, from_date, to_date)
        
        if stored_navs:
            # Convert Firestore data to expected format
            return [
                {
                    "date": nav.get("date") if isinstance(nav.get("date"), datetime) else nav.get("date"),
                    "nav": nav.get("nav"),
                    "source": nav.get("source", "mock"),
                    "freshness_ts": nav.get("freshness_ts")
                }
                for nav in stored_navs
            ]
        
        # If not in Firestore, generate and store
        if self.mode == "game":
            # Use mock NAV generator with deterministic seed
            seed = hash(asset_id)
            navs = self.mock_generator.generate_history(
                asset_id=asset_id,
                seed=seed,
                from_date=from_date,
                to_date=to_date
            )
        else:
            # TODO: Fetch real NAVs from partner API or data provider
            # For MVP: Return mock even in "live" mode
            navs = self.mock_generator.generate_history(
                asset_id=asset_id,
                seed=hash(asset_id),
                from_date=from_date,
                to_date=to_date
            )
        
        # Store in Firestore for future queries
        batch_docs = []
        for nav in navs:
            nav_id = f"nav_{asset_id}_{nav['date'].isoformat()}"
            batch_docs.append({
                "id": nav_id,
                "data": {
                    "asset_id": asset_id,
                    "date": nav["date"],
                    "nav": nav["nav"],
                    "source": nav.get("source", "mock"),
                    "freshness_ts": nav.get("freshness_ts", nav["date"])
                }
            })
        
        if batch_docs:
            nav_history_service.batch_create("nav_history", batch_docs)
        
        return navs
    
    async def get_latest_price(self, asset_id: str) -> Dict:
        """
        Get latest price for an asset
        Returns: {price, source, freshness_ts, is_realtime}
        """
        # Try to get from Firestore first
        latest_nav = nav_history_service.get_latest_nav(asset_id)
        
        if latest_nav:
            return {
                "price": latest_nav.get("nav"),
                "source": latest_nav.get("source", "mock"),
                "freshness_ts": latest_nav.get("freshness_ts"),
                "is_realtime": latest_nav.get("source") != "mock"
            }
        
        # If not in Firestore, generate
        if self.mode == "game":
            # Mock price with deterministic seed
            seed = hash(asset_id)
            nav = self.mock_generator.get_price_at_date(
                asset_id=asset_id,
                seed=seed,
                date=datetime.now()
            )
            result = {
                "price": nav,
                "source": "mock",
                "freshness_ts": datetime.now(),
                "is_realtime": False
            }
        else:
            # TODO: Fetch real-time price
            # For MVP: Return mock
            result = {
                "price": 100.0,  # Mock
                "source": "ngx",
                "freshness_ts": datetime.now(),
                "is_realtime": True
            }
        
        # Store in Firestore
        nav_id = f"nav_{asset_id}_{datetime.now().isoformat()}"
        nav_history_service.create_document("nav_history", nav_id, {
            "asset_id": asset_id,
            "date": datetime.now(),
            "nav": result["price"],
            "source": result["source"],
            "freshness_ts": result["freshness_ts"]
        })
        
        return result

