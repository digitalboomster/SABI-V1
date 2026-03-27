"""
Rebalance routes
"""
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel
from typing import List, Optional, Dict
from app.services.rebalance_service import RebalanceService

router = APIRouter()


class RebalanceRequest(BaseModel):
    user_id: str
    portfolio_id: str
    method: str  # "auto" | "manual"


class RebalanceChange(BaseModel):
    from_asset: str
    to_asset: str
    units: float
    reason: str


class RebalanceResponse(BaseModel):
    rebalance_id: str
    events: List[RebalanceChange]


@router.post("/rebalance", response_model=RebalanceResponse)
async def rebalance_portfolio(request: RebalanceRequest):
    """
    Rebalance portfolio - auto or manual
    """
    try:
        rebalance_service = RebalanceService()
        
        result = await rebalance_service.rebalance(
            user_id=request.user_id,
            portfolio_id=request.portfolio_id,
            method=request.method
        )
        
        return RebalanceResponse(
            rebalance_id=result["rebalance_id"],
            events=[
                RebalanceChange(
                    from_asset=event["from_asset"],
                    to_asset=event["to_asset"],
                    units=event["units"],
                    reason=event["reason"]
                )
                for event in result["events"]
            ]
        )
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to rebalance: {str(e)}")

