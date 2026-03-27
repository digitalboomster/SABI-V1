"""
Portfolio Engine - AI-driven portfolio construction
"""
from typing import List, Dict
from app.services.firestore_service import asset_service


class PortfolioEngine:
    """Service for constructing AI-optimized portfolios"""
    
    async def construct(
        self,
        user_id: str,
        risk_persona: str,
        goals: List[Dict],
        shariah_filter: bool = False
    ) -> Dict:
        """
        Construct portfolio based on risk profile and goals
        Returns: { portfolio_id, allocations, expected_return, volatility }
        """
        # Query assets from Firestore
        all_assets = asset_service.get_all_assets()
        
        # Filter by shariah if needed
        if shariah_filter:
            all_assets = [a for a in all_assets if a.get("shariah", False)]
        
        # Categorize assets by type
        equity_assets = [a for a in all_assets if a.get("asset_type") in ["fund", "etf", "equity"]]
        fixed_income_assets = [a for a in all_assets if a.get("asset_type") == "bond"]
        money_market_assets = [a for a in all_assets if a.get("asset_type") == "fund" and "money" in a.get("name", "").lower()]
        
        # Mock portfolio construction based on risk persona
        risk_allocation_map = {
            "Conservative": {
                "equity": 0.30,
                "fixed_income": 0.50,
                "money_market": 0.20,
            },
            "Moderate": {
                "equity": 0.60,
                "fixed_income": 0.30,
                "money_market": 0.10,
            },
            "Aggressive": {
                "equity": 0.80,
                "fixed_income": 0.15,
                "money_market": 0.05,
            },
            "Ethical": {
                "equity": 0.50,
                "fixed_income": 0.30,
                "money_market": 0.20,
            },
        }
        
        allocation_map = risk_allocation_map.get(risk_persona, risk_allocation_map["Moderate"])
        
        # Select assets and create allocations
        allocations = []
        
        # Equity allocation (split between available equity assets)
        if equity_assets:
            equity_per_asset = allocation_map["equity"] / min(len(equity_assets), 2)
            for asset in equity_assets[:2]:  # Max 2 equity assets
                allocations.append({
                    "asset_id": asset["id"],
                    "weight": equity_per_asset
                })
        
        # Fixed income allocation
        if fixed_income_assets:
            bond_per_asset = allocation_map["fixed_income"] / min(len(fixed_income_assets), 1)
            for asset in fixed_income_assets[:1]:
                allocations.append({
                    "asset_id": asset["id"],
                    "weight": bond_per_asset
                })
        
        # Money market allocation
        if money_market_assets:
            mm_per_asset = allocation_map["money_market"] / min(len(money_market_assets), 1)
            for asset in money_market_assets[:1]:
                allocations.append({
                    "asset_id": asset["id"],
                    "weight": mm_per_asset
                })
        
        # If no assets found, use mock IDs (fallback)
        if not allocations:
            allocations = [
                {"asset_id": "asset_equity_1", "weight": allocation_map["equity"] * 0.5},
                {"asset_id": "asset_equity_2", "weight": allocation_map["equity"] * 0.5},
                {"asset_id": "asset_bond_1", "weight": allocation_map["fixed_income"]},
                {"asset_id": "asset_mm_1", "weight": allocation_map["money_market"]},
            ]
        
        # Calculate expected return and volatility
        expected_return_map = {
            "Conservative": 8.0,
            "Moderate": 12.0,
            "Aggressive": 15.0,
            "Ethical": 10.0,
        }
        
        volatility_map = {
            "Conservative": 5.0,
            "Moderate": 10.0,
            "Aggressive": 18.0,
            "Ethical": 8.0,
        }
        
        return {
            "portfolio_id": f"portfolio_{user_id}",
            "allocations": allocations,
            "expected_return": expected_return_map.get(risk_persona, 12.0),
            "volatility": volatility_map.get(risk_persona, 10.0),
        }

