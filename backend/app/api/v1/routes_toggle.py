"""
Mode toggle route (dev only)
"""
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel
from app.core.config import settings

router = APIRouter()


class ToggleModeRequest(BaseModel):
    mode: str  # "game" | "live"


class ToggleModeResponse(BaseModel):
    mode: str


@router.post("/toggle/mode", response_model=ToggleModeResponse)
async def toggle_mode(request: ToggleModeRequest):
    """
    Toggle between game and live mode (dev only)
    """
    if request.mode not in ["game", "live"]:
        raise HTTPException(status_code=400, detail="Mode must be 'game' or 'live'")
    
    # TODO: Store mode in database or cache for user
    # For MVP: Just return the requested mode
    # In production, this should be behind admin auth
    
    return ToggleModeResponse(mode=request.mode)

