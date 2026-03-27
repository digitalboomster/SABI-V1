"""
Mock NAV Generator - Deterministic NAV generation for Game Mode
Uses seed-based random walk to ensure reproducibility
"""
import hashlib
import random
from datetime import datetime, timedelta
from typing import List, Dict


class MockNAVGenerator:
    """Generates deterministic mock NAVs for Game Mode simulation"""
    
    def generate_history(
        self,
        asset_id: str,
        seed: int,
        from_date: datetime,
        to_date: datetime,
        base_nav: float = 100.0
    ) -> List[Dict]:
        """
        Generate deterministic NAV history using seed-based random walk
        """
        # Create deterministic random generator from seed
        rng = random.Random(seed)
        
        navs = []
        current_nav = base_nav
        current_date = from_date
        
        # Generate daily NAVs
        while current_date <= to_date:
            # Random walk: small percentage change per day
            daily_return = rng.gauss(0.001, 0.02)  # ~0.1% mean, 2% std dev
            
            # Ensure NAV never goes negative
            current_nav = max(current_nav * (1 + daily_return), base_nav * 0.1)
            
            navs.append({
                "date": current_date,
                "nav": round(current_nav, 4),
                "source": "mock",
                "freshness_ts": current_date
            })
            
            current_date += timedelta(days=1)
        
        return navs
    
    def get_price_at_date(
        self,
        asset_id: str,
        seed: int,
        date: datetime,
        base_nav: float = 100.0
    ) -> float:
        """
        Get price at specific date (deterministic)
        """
        # Generate single-day history and return last NAV
        history = self.generate_history(asset_id, seed, date, date, base_nav)
        if history:
            return history[-1]["nav"]
        return base_nav
    
    def apply_shock(
        self,
        base_nav: float,
        shock_percent: float,
        seed: int
    ) -> float:
        """
        Apply market shock (e.g., -10% crash)
        """
        return base_nav * (1 + shock_percent / 100.0)

