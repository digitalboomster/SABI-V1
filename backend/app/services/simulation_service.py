"""
Simulation Service - Handles Game Mode trades and settlement
"""
from datetime import datetime, timedelta
from typing import Dict
from app.services.market_data_service import MarketDataService
from app.services.mock_nav_generator import MockNAVGenerator
from app.services.firestore_service import trade_service


class SimulationService:
    """Service for executing simulated trades in Game Mode"""
    
    def __init__(self):
        self.market_service = MarketDataService()
        self.nav_generator = MockNAVGenerator()
    
    async def execute_trade(
        self,
        user_id: str,
        portfolio_id: str,
        asset_id: str,
        action: str,  # "subscribe" | "redeem"
        amount: float,
        timestamp: datetime
    ) -> Dict:
        """
        Execute simulated trade
        Returns: {trade_id, status, units, nav_at_trade, expected_settlement}
        """
        # Get NAV at trade time
        seed = hash(asset_id)
        nav = self.nav_generator.get_price_at_date(asset_id, seed, timestamp)
        
        # Calculate units
        units = amount / nav
        
        # Settlement delay (T+1 for funds, T+0 for money market)
        settlement_delay_hours = 24  # T+1 settlement
        expected_settlement = timestamp + timedelta(hours=settlement_delay_hours)
        
        # Generate trade ID
        trade_id = f"trade_{user_id}_{asset_id}_{int(timestamp.timestamp())}"
        
        # Store trade in Firestore
        trade_data = {
            "user_id": user_id,
            "portfolio_id": portfolio_id,
            "asset_id": asset_id,
            "action": action,
            "amount": amount,
            "units": round(units, 6),
            "nav_at_trade": nav,
            "mode": "game",
            "status": "pending_settlement",
            "simulated_trade_id": trade_id,
            "created_at": timestamp,
            "expected_settlement": expected_settlement
        }
        
        trade_service.create_document("trades", trade_id, trade_data)
        
        return {
            "trade_id": trade_id,
            "status": "pending_settlement",
            "units": round(units, 6),
            "nav_at_trade": nav,
            "expected_settlement": expected_settlement
        }
    
    async def settle_trade(self, trade_id: str) -> Dict:
        """
        Settle a pending trade (called by settlement job)
        """
        # Update trade status in Firestore
        trade = trade_service.get_document("trades", trade_id)
        if trade:
            trade_service.update_document("trades", trade_id, {
                "status": "settled",
                "settled_at": datetime.now()
            })
        
        return {
            "trade_id": trade_id,
            "status": "settled",
            "settled_at": datetime.now()
        }

