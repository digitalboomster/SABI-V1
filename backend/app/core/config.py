"""
Configuration settings for the backend
"""
from pydantic_settings import BaseSettings
from typing import List, Optional
from pathlib import Path
from dotenv import load_dotenv
import os

# Load .env from project root (../../.env relative to backend/app/core/config.py)
root_env_path = Path(__file__).parent.parent.parent.parent / ".env"
if root_env_path.exists():
    load_dotenv(root_env_path)
else:
    # Fallback: try current directory
    load_dotenv()


class Settings(BaseSettings):
    """Application settings"""
    
    # API Configuration
    API_V1_PREFIX: str = "/api/v1"
    SECRET_KEY: str = "dev-secret-key-change-in-production"
    ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 30
    
    # Firebase
    FIREBASE_CREDENTIALS_PATH: Optional[str] = None
    
    # CORS
    ALLOWED_ORIGINS: List[str] = [
        "http://localhost:3000",
        "http://localhost:8080",
        "*"  # Remove in production
    ]
    
    # LLM Services - loaded from root .env
    OPENAI_API_KEY: str = os.getenv("OPENAI_API_KEY", "")
    
    # Mode (game|live)
    DEFAULT_MODE: str = "game"
    
    class Config:
        env_file = None  # Don't auto-load, we load manually from root
        case_sensitive = True


settings = Settings()

