"""
Project Pollinate API - FastAPI Backend
Main entry point for the backend service
"""
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from contextlib import asynccontextmanager
from app.core.config import settings
from app.firebase import initialize_firebase
from app.api.v1 import (
    routes_auth, routes_risk, routes_portfolio, routes_market,
    routes_simulate, routes_partner, routes_rebalance, routes_insights, routes_toggle
)


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Startup and shutdown events"""
    # Startup: Initialize Firebase Admin
    try:
        initialize_firebase(credentials_path=settings.FIREBASE_CREDENTIALS_PATH)
        print("✅ Firebase Admin initialized")
    except Exception as e:
        print(f"⚠️ Warning: Firebase Admin initialization failed: {e}")
        print("   Some features may not work without Firebase")
    
    yield
    
    # Shutdown: Cleanup if needed
    pass


app = FastAPI(
    title="Project Pollinate API",
    version="1.0",
    description="Savvy Bee Invest - AI Robo-Advisor API",
    lifespan=lifespan,
)

# CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.ALLOWED_ORIGINS,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Include routers
app.include_router(routes_auth.router, prefix="/api/v1/auth", tags=["auth"])
app.include_router(routes_risk.router, prefix="/api/v1/risk", tags=["risk"])
app.include_router(routes_portfolio.router, prefix="/api/v1/portfolio", tags=["portfolio"])
app.include_router(routes_market.router, prefix="/api/v1/market", tags=["market"])
app.include_router(routes_simulate.router, prefix="/api/v1/simulate", tags=["simulate"])
app.include_router(routes_partner.router, prefix="/api/v1/partner", tags=["partner"])
app.include_router(routes_rebalance.router, prefix="/api/v1", tags=["rebalance"])
app.include_router(routes_insights.router, prefix="/api/v1/insights", tags=["insights"])
app.include_router(routes_toggle.router, prefix="/api/v1/toggle", tags=["toggle"])


@app.get("/")
async def root():
    return {"message": "Project Pollinate API", "version": "1.0"}


@app.get("/health")
async def health():
    return {"status": "healthy"}

