"""
Risk profiling routes - LLM-driven conversational risk assessment
"""
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel
from typing import List, Optional, Dict
from app.services.llm_service import LLMService

router = APIRouter()


class RiskProfileMessage(BaseModel):
    role: str  # "user" | "assistant" | "system"
    content: str


class RiskProfileRequest(BaseModel):
    user_id: str
    messages: List[RiskProfileMessage]


class RiskProfileResponse(BaseModel):
    risk_persona: str  # "Conservative" | "Moderate" | "Aggressive" | "Ethical"
    score: int  # 0-100
    biases: Dict[str, any]


@router.post("/profile", response_model=RiskProfileResponse)
async def create_risk_profile(request: RiskProfileRequest):
    """
    Create risk profile using LLM conversational assessment
    """
    llm_service = LLMService()
    
    try:
        # System prompt for risk profiler
        system_prompt = """You are an empathetic, concise, direct financial coach. 
Ask short conversational questions to determine time horizon, ability to tolerate loss, 
confidence, liquidity needs, and life events. Return a JSON strictly formatted: 
{ "risk_persona":"Conservative|Moderate|Aggressive|Ethical", "score":int(0-100), "biases":{...} }"""
        
        # Build conversation with system prompt
        messages = [
            {"role": "system", "content": system_prompt}
        ] + [{"role": msg.role, "content": msg.content} for msg in request.messages]
        
        # Call LLM
        result = await llm_service.chat_completion(messages)
        
        # Parse JSON response
        import json
        profile_data = json.loads(result)
        
        return RiskProfileResponse(
            risk_persona=profile_data.get("risk_persona", "Moderate"),
            score=profile_data.get("score", 50),
            biases=profile_data.get("biases", {})
        )
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to create risk profile: {str(e)}")

