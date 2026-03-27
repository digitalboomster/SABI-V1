"""
Firestore client wrapper with helper methods
"""
from typing import Dict, List, Optional, Any
from google.cloud.firestore_v1 import Client
from google.cloud.firestore_v1.base_query import BaseQuery
from app.firebase import get_firestore_client


class FirestoreClient:
    """Wrapper around Firestore client with convenience methods"""
    
    def __init__(self):
        self._client: Optional[Client] = None
    
    @property
    def client(self) -> Client:
        """Get Firestore client instance"""
        if self._client is None:
            self._client = get_firestore_client()
        return self._client
    
    def collection(self, collection_name: str):
        """Get a collection reference"""
        return self.client.collection(collection_name)
    
    def document(self, collection_name: str, document_id: str):
        """Get a document reference"""
        return self.collection(collection_name).document(document_id)
    
    def create(self, collection_name: str, document_id: str, data: Dict) -> str:
        """Create a document"""
        doc_ref = self.document(collection_name, document_id)
        doc_ref.set(data)
        return document_id
    
    def get(self, collection_name: str, document_id: str) -> Optional[Dict]:
        """Get a document by ID"""
        doc_ref = self.document(collection_name, document_id)
        doc = doc_ref.get()
        if doc.exists:
            return {**doc.to_dict(), 'id': doc.id}
        return None
    
    def update(self, collection_name: str, document_id: str, data: Dict):
        """Update a document"""
        doc_ref = self.document(collection_name, document_id)
        doc_ref.update(data)
    
    def delete(self, collection_name: str, document_id: str):
        """Delete a document"""
        doc_ref = self.document(collection_name, document_id)
        doc_ref.delete()
    
    def query(self, collection_name: str, filters: List[tuple] = None, order_by: str = None, limit: int = None) -> List[Dict]:
        """
        Query a collection
        
        Args:
            collection_name: Name of the collection
            filters: List of tuples (field, operator, value) e.g. [('status', '==', 'active')]
            order_by: Field to order by
            limit: Maximum number of results
        """
        query = self.collection(collection_name)
        
        if filters:
            for field, operator, value in filters:
                query = query.where(field, operator, value)
        
        if order_by:
            query = query.order_by(order_by)
        
        if limit:
            query = query.limit(limit)
        
        docs = query.stream()
        return [{**doc.to_dict(), 'id': doc.id} for doc in docs]
    
    def batch_create(self, collection_name: str, documents: List[Dict[str, Any]]):
        """
        Batch create documents
        
        Args:
            collection_name: Name of the collection
            documents: List of dicts with 'id' and 'data' keys
        """
        if not documents:
            return
        
        batch = self.client.batch()
        
        for doc in documents:
            doc_id = doc.get('id')
            data = doc.get('data', doc)
            if doc_id:
                doc_ref = self.document(collection_name, doc_id)
            else:
                doc_ref = self.collection(collection_name).document()
            batch.set(doc_ref, data)
        
        batch.commit()


# Global instance
firestore_client = FirestoreClient()

