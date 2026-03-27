"""
Insights routes - LLM-generated portfolio explanations
"""
from fastapi import APIRouter, HTTPException, Query
from pydantic import BaseModel
from typing import List, Optional, Dict
from app.services.llm_service import LLMService

router = APIRouter()


class InsightAction(BaseModel):
    type: str
    reason: str


class PortfolioInsightResponse(BaseModel):
    narrative: str
    teachable_moment: str
    actions: Optional[List[InsightAction]] = None


@router.get("/portfolio", response_model=PortfolioInsightResponse)
async def get_portfolio_insights(
    user_id: str = Query(..., description="User ID"),
    portfolio_id: str = Query(..., description="Portfolio ID"),
    lookback_days: int = Query(90, description="Days to look back")
):
    """
    Get AI-generated portfolio insights and explanations
    """
    try:
        llm_service = LLMService()
        
        # TODO: Fetch portfolio data from database
        # For MVP: Use mock data
        allocations = [
            {"asset_id": "asset_equity_ngx_1", "weight": 0.30},
            {"asset_id": "asset_equity_ngx_2", "weight": 0.30},
            {"asset_id": "asset_bond_fgn_1", "weight": 0.25},
            {"asset_id": "asset_mm_1", "weight": 0.15},
        ]
        
        goals = [
            {"goal_id": "goal_1", "target_amount": 5000000.0, "horizon_years": 5}
        ]
        
        # Generate explanation
        explanation = await llm_service.explain_portfolio(
            portfolio_id=portfolio_id,
            allocations=allocations,
            goals=goals
        )
        
        return PortfolioInsightResponse(
            narrative=explanation["narrative"],
            teachable_moment=explanation["teachable_moment"],
            actions=[
                InsightAction(type="rebalance", reason="Equity allocation drifted +7%")
            ]
        )
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to generate insights: {str(e)}")

