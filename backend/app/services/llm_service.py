"""
LLM Service - Handles OpenAI API calls
"""
import os
import json
from typing import List, Dict
import openai
from app.core.config import settings


class LLMService:
    """Service for LLM interactions (risk profiling, portfolio explanations)"""
    
    def __init__(self):
        self.openai_client = None
        # API keys are loaded from root .env via settings
        if settings.OPENAI_API_KEY:
            openai.api_key = settings.OPENAI_API_KEY
            self.openai_client = openai
        
        # Verify API keys are loaded
        if not settings.OPENAI_API_KEY:
            print("⚠️ Warning: No OpenAI API key configured. LLM features will use mocks.")
    
    async def chat_completion(self, messages: List[Dict[str, str]]) -> str:
        """
        Call LLM with messages and return response
        For MVP: Returns mocked structured JSON response
        """
        # TODO: Implement actual OpenAI API call
        # For MVP, return mock response based on messages
        
        # Extract user responses to determine risk profile
        user_messages = [msg["content"] for msg in messages if msg["role"] == "user"]
        
        # Mock risk profiling logic (simple keyword-based for MVP)
        risk_score = 50  # Default moderate
        risk_persona = "Moderate"
        biases = {}
        
        if user_messages:
            last_message = user_messages[-1].lower()
            
            # Simple keyword matching (replace with actual LLM call)
            if any(word in last_message for word in ["conservative", "safe", "low risk"]):
                risk_score = 30
                risk_persona = "Conservative"
                biases["loss_aversion"] = 0.8
            elif any(word in last_message for word in ["aggressive", "growth", "high risk"]):
                risk_score = 75
                risk_persona = "Aggressive"
                biases["overconfidence"] = 0.7
        
        # Return structured JSON response
        return json.dumps({
            "risk_persona": risk_persona,
            "score": risk_score,
            "biases": biases
        })
    
    async def explain_portfolio(
        self, 
        portfolio_id: str, 
        allocations: List[Dict], 
        goals: List[Dict]
    ) -> Dict[str, str]:
        """
        Generate portfolio explanation narrative
        Returns: { narrative: str, teachable_moment: str, quiz_question: str }
        """
        # TODO: Implement actual LLM call
        # For MVP, return mock explanation
        
        return {
            "narrative": (
                f"Your portfolio is optimized for your goals. "
                f"With {len(allocations)} assets, we've balanced growth and stability. "
                f"Recent market movements show consistent performance aligned with your risk profile."
            ),
            "teachable_moment": (
                "Diversification across asset classes reduces risk while maintaining growth potential. "
                "Your allocation adjusts automatically based on market conditions."
            ),
            "quiz_question": "What percentage of your portfolio is allocated to equities?"
        }

