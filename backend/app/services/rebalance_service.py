"""
Rebalance Service - Auto/manual portfolio rebalancing
"""
from typing import Dict, List
from datetime import datetime
from app.services.market_data_service import MarketDataService
from app.services.firestore_service import portfolio_service, firestore_service


class RebalanceService:
    """Service for portfolio rebalancing"""
    
    def __init__(self):
        self.market_service = MarketDataService()
        self.drift_threshold = 0.05  # 5% drift triggers rebalance
    
    async def rebalance(
        self,
        user_id: str,
        portfolio_id: str,
        method: str  # "auto" | "manual"
    ) -> Dict:
        """
        Rebalance portfolio based on target allocations
        Returns: {rebalance_id, events: [{from_asset, to_asset, units, reason}]}
        """
        # Get portfolio from Firestore
        portfolio = portfolio_service.get_document("portfolios", portfolio_id)
        
        if not portfolio:
            # Fallback to mock data
            target_allocations = {
                "asset_equity_ngx_1": 0.30,
                "asset_equity_ngx_2": 0.30,
                "asset_bond_fgn_1": 0.25,
                "asset_mm_1": 0.15,
            }
        else:
            # Convert allocations list to dict for easier lookup
            allocations_list = portfolio.get("allocations", [])
            target_allocations = {
                alloc["asset_id"]: alloc["weight"]
                for alloc in allocations_list
            }
        
        # Calculate current allocations (mock - would query actual holdings from trades)
        # TODO: Calculate from actual trades and holdings
        current_allocations = {
            asset_id: weight * 1.1  # Mock 10% drift
            for asset_id, weight in target_allocations.items()
        }
        
        # Normalize current allocations
        total_current = sum(current_allocations.values())
        if total_current > 0:
            current_allocations = {
                k: v / total_current
                for k, v in current_allocations.items()
            }
        
        # Calculate drift
        events = []
        total_value = 100000.0  # Mock portfolio value (would calculate from holdings)
        
        for asset_id, target_weight in target_allocations.items():
            current_weight = current_allocations.get(asset_id, 0.0)
            drift = current_weight - target_weight
            
            if abs(drift) > self.drift_threshold:
                # Need to rebalance
                target_value = total_value * target_weight
                current_value = total_value * current_weight
                adjustment = target_value - current_value
                
                if adjustment > 0:
                    # Need to buy more
                    # Find asset to sell from (simplified: sell from overweight)
                    from_asset = None
                    for other_id, other_weight in current_allocations.items():
                        if other_id != asset_id and other_weight > target_allocations.get(other_id, 0):
                            from_asset = other_id
                            break
                    
                    if from_asset:
                        # Get NAVs for calculation
                        nav_to = await self.market_service.get_latest_price(asset_id)
                        nav_from = await self.market_service.get_latest_price(from_asset)
                        
                        units_to_buy = adjustment / nav_to["price"]
                        units_to_sell = adjustment / nav_from["price"]
                        
                        events.append({
                            "from_asset": from_asset,
                            "to_asset": asset_id,
                            "units": abs(units_to_sell),
                            "reason": f"Rebalancing: {asset_id} drifted {drift*100:.1f}% from target. "
                                     f"Moving {abs(adjustment):.2f} from {from_asset} to {asset_id}."
                        })
        
        rebalance_id = f"rebalance_{portfolio_id}_{int(datetime.now().timestamp())}"
        
        # Store rebalance event in Firestore
        if events:
            firestore_service.create_document("rebalance_events", rebalance_id, {
                "portfolio_id": portfolio_id,
                "changes": events,
                "reason": f"Auto rebalance via {method} method",
                "timestamp": datetime.now()
            })
        
        return {
            "rebalance_id": rebalance_id,
            "events": events
        }
    
    async def check_drift(self, portfolio_id: str) -> Dict:
        """
        Check if portfolio has drifted beyond threshold
        Returns: {needs_rebalance: bool, drift_details: [...]}
        """
        # Get portfolio from Firestore
        portfolio = portfolio_service.get_document("portfolios", portfolio_id)
        
        if not portfolio:
            return {
                "needs_rebalance": False,
                "drift_details": []
            }
        
        # TODO: Calculate actual drift from holdings
        # For MVP: Return mock drift
        allocations_list = portfolio.get("allocations", [])
        drift_details = []
        needs_rebalance = False
        
        for alloc in allocations_list[:1]:  # Check first allocation as example
            asset_id = alloc["asset_id"]
            target_weight = alloc["weight"]
            current_weight = target_weight * 1.1  # Mock 10% drift
            
            drift = current_weight - target_weight
            if abs(drift) > self.drift_threshold:
                needs_rebalance = True
                drift_details.append({
                    "asset_id": asset_id,
                    "target_weight": target_weight,
                    "current_weight": current_weight,
                    "drift": drift
                })
        
        return {
            "needs_rebalance": needs_rebalance,
            "drift_details": drift_details
        }

