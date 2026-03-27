"""
Market data routes - NAVs and prices
"""
from fastapi import APIRouter, Query, HTTPException
from pydantic import BaseModel
from typing import List, Optional
from datetime import datetime
from app.services.market_data_service import MarketDataService

router = APIRouter()


class NAVPoint(BaseModel):
    date: datetime
    nav: float
    source: str
    freshness_ts: Optional[datetime] = None


class NAVsResponse(BaseModel):
    asset_id: str
    navs: List[NAVPoint]


@router.get("/navs")
async def get_navs(
    assets: str = Query(..., description="Comma-separated asset IDs"),
    from_date: str = Query(..., description="Start date (YYYY-MM-DD)"),
    to_date: str = Query(..., description="End date (YYYY-MM-DD)")
):
    """
    Get NAV history for assets
    """
    try:
        asset_list = [a.strip() for a in assets.split(",")]
        market_service = MarketDataService()
        
        from_dt = datetime.fromisoformat(from_date)
        to_dt = datetime.fromisoformat(to_date)
        
        results = []
        for asset_id in asset_list:
            navs = await market_service.get_nav_history(asset_id, from_dt, to_dt)
            results.append({
                "asset_id": asset_id,
                "navs": [
                    {
                        "date": nav["date"],
                        "nav": nav["nav"],
                        "source": nav["source"],
                        "freshness_ts": nav.get("freshness_ts")
                    }
                    for nav in navs
                ]
            })
        
        return results
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to fetch NAVs: {str(e)}")


class PriceResponse(BaseModel):
    asset_id: str
    last_price: float
    source: str
    freshness_ts: Optional[datetime] = None
    is_realtime: bool = False


@router.get("/price")
async def get_price(asset: str = Query(..., description="Asset ID or ticker")):
    """
    Get latest price for an asset
    """
    try:
        market_service = MarketDataService()
        price_data = await market_service.get_latest_price(asset)
        
        return PriceResponse(
            asset_id=asset,
            last_price=price_data["price"],
            source=price_data["source"],
            freshness_ts=price_data.get("freshness_ts"),
            is_realtime=price_data.get("is_realtime", False)
        )
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to fetch price: {str(e)}")

