#!/bin/bash
# Fix -G flag issue for Xcode 26 compatibility
# Run this after pod install

echo "Fixing -G flag issue..."

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PBXPROJ_PATH="$SCRIPT_DIR/Pods/Pods.xcodeproj/project.pbxproj"

# Fix project.pbxproj
if [ -f "$PBXPROJ_PATH" ]; then
    echo "Fixing Pods project.pbxproj..."
    PBX_PATH="$PBXPROJ_PATH" python3 << 'PYEOF'
import os
import re
pbxproj_path = os.environ['PBX_PATH']
with open(pbxproj_path, 'r') as f:
    content = f.read()

# Remove standalone -G flags (not -GCC)
content = re.sub(r'(\s)-G(\s)', r'\1\2', content)
content = re.sub(r'(\s)-G"', r'"', content)
content = re.sub(r'"-G(\s)', r'"\1', content)
content = re.sub(r'=\s*-G\s+', '= ', content)
content = re.sub(r'=\s*-G"', '="', content)

with open(pbxproj_path, 'w') as f:
    f.write(content)
print("Fixed project.pbxproj")
PYEOF
    # Replace problematic -GCC flags that trigger the -G compiler option
    perl -pi -e 's/-GCC_WARN_INHIBIT_ALL_WARNINGS/-Wno-everything/g' "$PBXPROJ_PATH"
fi

# Fix all xcconfig files
echo "Fixing xcconfig files..."
TARGET_SUPPORT_DIR="$SCRIPT_DIR/Pods/Target Support Files"
find "$TARGET_SUPPORT_DIR" -name "*.xcconfig" -exec sed -i '' 's/\s-G\s/ /g' {} +
find "$TARGET_SUPPORT_DIR" -name "*.xcconfig" -exec sed -i '' 's/\s-G"/"/g' {} +
find "$TARGET_SUPPORT_DIR" -name "*.xcconfig" -exec sed -i '' 's/"-G\s/"/g' {} +

echo "Done fixing -G flags"

