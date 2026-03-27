"""
Firebase Admin SDK initialization
"""
import firebase_admin
from firebase_admin import credentials, firestore
import os
from pathlib import Path


def initialize_firebase(credentials_path: str = None):
    """
    Initialize Firebase Admin SDK
    
    Args:
        credentials_path: Path to service account JSON file or GoogleService-Info.plist
    """
    try:
        # Check if already initialized
        if firebase_admin._apps:
            return firebase_admin.get_app()
        
        if credentials_path:
            if credentials_path.endswith('.json'):
                # Service account JSON
                cred = credentials.Certificate(credentials_path)
            elif credentials_path.endswith('.plist'):
                # iOS plist file - would need conversion to JSON
                # For now, use default credentials if available
                cred = credentials.ApplicationDefault()
            else:
                raise ValueError("Credentials file must be .json or .plist")
        else:
            # Try default credentials (environment variable or default location)
            try:
                cred = credentials.ApplicationDefault()
            except Exception:
                # Fallback: try to find credentials in common locations
                project_root = Path(__file__).parent.parent.parent.parent
                possible_paths = [
                    project_root / "firebase-credentials.json",
                    project_root / "backend" / "firebase-credentials.json",
                    project_root / "ios" / "Runner" / "GoogleService-Info.plist",
                ]
                
                cred = None
                for path in possible_paths:
                    if path.exists():
                        if path.suffix == '.json':
                            cred = credentials.Certificate(str(path))
                            break
                        # For plist, would need conversion - using default for now
                
                if not cred:
                    raise ValueError(
                        "Firebase credentials not found. "
                        "Please provide FIREBASE_CREDENTIALS_PATH or place firebase-credentials.json in backend/"
                    )
        
        app = firebase_admin.initialize_app(cred)
        return app
        
    except Exception as e:
        raise Exception(f"Failed to initialize Firebase Admin: {e}")


def get_firestore_client():
    """
    Get Firestore client instance
    """
    # Ensure Firebase is initialized
    if not firebase_admin._apps:
        initialize_firebase()
    
    return firestore.client()

