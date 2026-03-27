"""
Generate OpenAPI spec from FastAPI app
Run: python generate_openapi.py
"""
import json
from app.main import app

# Generate OpenAPI schema
openapi_schema = app.openapi()

# Save to file
with open("docs/openapi.yaml", "w") as f:
    import yaml
    yaml.dump(openapi_schema, f, default_flow_style=False, sort_keys=False)

print("✅ OpenAPI spec generated: docs/openapi.yaml")

