"""
Partner routes - Live Mode trading stubs
"""
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel
from typing import Optional
from app.services.partner_service import PartnerService

router = APIRouter()


class PartnerExecuteRequest(BaseModel):
    user_id: str
    portfolio_id: str
    asset_ticker: str
    amount: float
    client_reference: str


class PartnerExecuteResponse(BaseModel):
    order_id: str
    status: str  # "accepted" | "pending" | "rejected"
    execution_details: Optional[dict] = None


@router.post("/execute", response_model=PartnerExecuteResponse)
async def execute_partner_trade(request: PartnerExecuteRequest):
    """
    Execute a live trade via partner API (stub for MVP)
    """
    try:
        partner_service = PartnerService()
        
        result = await partner_service.execute_trade(
            user_id=request.user_id,
            portfolio_id=request.portfolio_id,
            asset_ticker=request.asset_ticker,
            amount=request.amount,
            client_reference=request.client_reference
        )
        
        return PartnerExecuteResponse(
            order_id=result["order_id"],
            status=result["status"],
            execution_details=result.get("execution_details")
        )
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to execute partner trade: {str(e)}")

