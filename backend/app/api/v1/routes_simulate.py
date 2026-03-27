"""
Simulation routes - Game Mode trading
"""
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel
from typing import Optional
from datetime import datetime
from app.services.simulation_service import SimulationService

router = APIRouter()


class SimulateTradeRequest(BaseModel):
    user_id: str
    portfolio_id: str
    asset_id: str
    action: str  # "subscribe" | "redeem"
    amount: float
    timestamp: Optional[datetime] = None


class SimulateTradeResponse(BaseModel):
    trade_id: str
    status: str  # "pending_settlement" | "settled" | "failed"
    units: float
    nav_at_trade: float
    expected_settlement: Optional[datetime] = None


@router.post("/trade", response_model=SimulateTradeResponse)
async def simulate_trade(request: SimulateTradeRequest):
    """
    Execute a simulated trade in Game Mode
    """
    try:
        sim_service = SimulationService()
        
        result = await sim_service.execute_trade(
            user_id=request.user_id,
            portfolio_id=request.portfolio_id,
            asset_id=request.asset_id,
            action=request.action,
            amount=request.amount,
            timestamp=request.timestamp or datetime.now()
        )
        
        return SimulateTradeResponse(
            trade_id=result["trade_id"],
            status=result["status"],
            units=result["units"],
            nav_at_trade=result["nav_at_trade"],
            expected_settlement=result.get("expected_settlement")
        )
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to execute trade: {str(e)}")

