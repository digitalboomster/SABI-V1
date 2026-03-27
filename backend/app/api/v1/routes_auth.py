"""
Authentication routes
"""
from fastapi import APIRouter, HTTPException, Depends
from pydantic import BaseModel, EmailStr
from typing import Optional

router = APIRouter()


class LoginRequest(BaseModel):
    email: EmailStr
    password: Optional[str] = None  # For magic link, password may be None


class LoginResponse(BaseModel):
    token: str
    user: dict


@router.post("/login", response_model=LoginResponse)
async def login(request: LoginRequest):
    """
    Login endpoint - supports email+password or magic link
    """
    # TODO: Implement Supabase auth integration
    # For MVP: return stub token
    return {
        "token": "stub_jwt_token",
        "user": {
            "id": "user_123",
            "email": request.email,
            "name": "Demo User"
        }
    }


@router.post("/magic-link")
async def send_magic_link(email: EmailStr):
    """
    Send magic link for passwordless auth
    """
    # TODO: Implement magic link via Supabase
    return {"message": "Magic link sent to email"}

