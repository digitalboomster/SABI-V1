"""
Firestore Service - Generic CRUD operations and query helpers
"""
from typing import Dict, List, Optional, Any
from datetime import datetime
from app.firebase.firestore_client import firestore_client
from google.cloud.firestore_v1.base_query import FieldFilter


class FirestoreService:
    """Service for Firestore operations"""
    
    def __init__(self):
        self.client = firestore_client
    
    def create_document(self, collection: str, document_id: str, data: Dict) -> str:
        """Create a document in a collection"""
        # Convert datetime objects to Firestore timestamps
        data = self._prepare_data(data)
        return self.client.create(collection, document_id, data)
    
    def get_document(self, collection: str, document_id: str) -> Optional[Dict]:
        """Get a document by ID"""
        return self.client.get(collection, document_id)
    
    def update_document(self, collection: str, document_id: str, data: Dict):
        """Update a document"""
        data = self._prepare_data(data)
        self.client.update(collection, document_id, data)
    
    def delete_document(self, collection: str, document_id: str):
        """Delete a document"""
        self.client.delete(collection, document_id)
    
    def query_collection(
        self,
        collection: str,
        filters: List[tuple] = None,
        order_by: str = None,
        limit: int = None
    ) -> List[Dict]:
        """
        Query a collection
        
        Args:
            collection: Collection name
            filters: List of (field, operator, value) tuples
            order_by: Field to order by
            limit: Maximum results
        """
        return self.client.query(collection, filters, order_by, limit)
    
    def batch_create(self, collection: str, documents: List[Dict[str, Any]]):
        """Batch create documents"""
        # Prepare data for each document
        prepared_docs = []
        for doc in documents:
            if isinstance(doc, dict):
                doc_id = doc.get('id')
                data = doc.get('data', doc)
                # Remove 'id' from data if it's there (already handled by doc_id)
                if 'id' in data and doc_id:
                    data = {k: v for k, v in data.items() if k != 'id'}
                prepared_docs.append({
                    'id': doc_id,
                    'data': self._prepare_data(data)
                })
        self.client.batch_create(collection, prepared_docs)
    
    def _prepare_data(self, data: Dict) -> Dict:
        """Prepare data for Firestore (convert datetime, etc.)"""
        prepared = {}
        for key, value in data.items():
            if isinstance(value, datetime):
                # Firestore handles datetime natively, but ensure timezone-aware
                prepared[key] = value
            elif isinstance(value, dict):
                prepared[key] = self._prepare_data(value)
            elif isinstance(value, list):
                prepared[key] = [
                    self._prepare_data(item) if isinstance(item, dict) else item
                    for item in value
                ]
            else:
                prepared[key] = value
        return prepared


# Collection-specific helper methods
class UserService(FirestoreService):
    """Service for user operations"""
    
    def get_user_by_email(self, email: str) -> Optional[Dict]:
        """Get user by email"""
        results = self.query_collection("users", filters=[("email", "==", email)], limit=1)
        return results[0] if results else None
    
    def create_user(self, user_id: str, email: str, name: str = None, **kwargs) -> str:
        """Create a new user"""
        data = {
            "email": email,
            "name": name,
            "created_at": datetime.now(),
            **kwargs
        }
        return self.create_document("users", user_id, data)


class PortfolioService(FirestoreService):
    """Service for portfolio operations"""
    
    def get_user_portfolios(self, user_id: str) -> List[Dict]:
        """Get all portfolios for a user"""
        return self.query_collection("portfolios", filters=[("user_id", "==", user_id)])
    
    def create_portfolio(
        self,
        portfolio_id: str,
        user_id: str,
        name: str,
        mode: str,
        allocations: List[Dict],
        **kwargs
    ) -> str:
        """Create a new portfolio"""
        data = {
            "user_id": user_id,
            "name": name,
            "mode": mode,
            "allocations": allocations,
            "created_at": datetime.now(),
            **kwargs
        }
        return self.create_document("portfolios", portfolio_id, data)


class AssetService(FirestoreService):
    """Service for asset operations"""
    
    def get_asset_by_ticker(self, ticker: str) -> Optional[Dict]:
        """Get asset by ticker"""
        results = self.query_collection("assets", filters=[("ticker", "==", ticker)], limit=1)
        return results[0] if results else None
    
    def get_all_assets(self) -> List[Dict]:
        """Get all assets"""
        return self.query_collection("assets")


class TradeService(FirestoreService):
    """Service for trade operations"""
    
    def get_user_trades(self, user_id: str, limit: int = None) -> List[Dict]:
        """Get all trades for a user"""
        return self.query_collection(
            "trades",
            filters=[("user_id", "==", user_id)],
            order_by="created_at",
            limit=limit
        )
    
    def get_portfolio_trades(self, portfolio_id: str) -> List[Dict]:
        """Get all trades for a portfolio"""
        return self.query_collection(
            "trades",
            filters=[("portfolio_id", "==", portfolio_id)],
            order_by="created_at"
        )


class NAVHistoryService(FirestoreService):
    """Service for NAV history operations"""
    
    def get_asset_nav_history(
        self,
        asset_id: str,
        from_date: datetime = None,
        to_date: datetime = None
    ) -> List[Dict]:
        """Get NAV history for an asset"""
        filters = [("asset_id", "==", asset_id)]
        
        if from_date:
            filters.append(("date", ">=", from_date))
        if to_date:
            filters.append(("date", "<=", to_date))
        
        return self.query_collection(
            "nav_history",
            filters=filters,
            order_by="date"
        )
    
    def get_latest_nav(self, asset_id: str) -> Optional[Dict]:
        """Get latest NAV for an asset"""
        results = self.query_collection(
            "nav_history",
            filters=[("asset_id", "==", asset_id)],
            order_by="date",
            limit=1
        )
        return results[0] if results else None


# Global instances
firestore_service = FirestoreService()
user_service = UserService()
portfolio_service = PortfolioService()
asset_service = AssetService()
trade_service = TradeService()
nav_history_service = NAVHistoryService()

