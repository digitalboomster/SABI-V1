"""
Portfolio construction routes
"""
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel
from typing import List, Optional, Dict
from app.services.portfolio_engine import PortfolioEngine

router = APIRouter()


class Goal(BaseModel):
    goal_id: str
    target_amount: float
    horizon_years: int


class PortfolioOptions(BaseModel):
    shariah: bool = False


class PortfolioConstructRequest(BaseModel):
    user_id: str
    risk_persona: str
    goals: List[Goal]
    options: Optional[PortfolioOptions] = PortfolioOptions()


class AssetAllocation(BaseModel):
    asset_id: str
    weight: float  # 0.0-1.0


class PortfolioConstructResponse(BaseModel):
    portfolio_id: str
    allocations: List[AssetAllocation]
    expected_return: float  # annual %
    volatility: float  # annual %


@router.post("/construct", response_model=PortfolioConstructResponse)
async def construct_portfolio(request: PortfolioConstructRequest):
    """
    Construct AI-optimized portfolio based on risk profile and goals
    """
    try:
        portfolio_engine = PortfolioEngine()
        
        result = await portfolio_engine.construct(
            user_id=request.user_id,
            risk_persona=request.risk_persona,
            goals=request.goals,
            shariah_filter=request.options.shariah
        )
        
        return PortfolioConstructResponse(
            portfolio_id=result["portfolio_id"],
            allocations=[
                AssetAllocation(asset_id=alloc["asset_id"], weight=alloc["weight"])
                for alloc in result["allocations"]
            ],
            expected_return=result["expected_return"],
            volatility=result["volatility"]
        )
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to construct portfolio: {str(e)}")

