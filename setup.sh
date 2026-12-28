#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
if ! command -v xcodegen >/dev/null; then
  echo "Install XcodeGen with: brew install xcodegen"
  exit 1
fi
xcodegen generate
# Older XcodeGen releases used the old Watch directory for the modern
# watchOS app target. Xcode 26 expects the single-target app in PlugIns.
if [[ "$(xcodebuild -version | head -1 | awk '{print $2}' | cut -d. -f1)" -ge 26 ]]; then
  python3 - <<'PY'
from pathlib import Path
p = Path("WristControl.xcodeproj/project.pbxproj")
s = p.read_text().replace('dstPath = "$(CONTENTS_FOLDER_PATH)/Watch";', 'dstPath = "";').replace('dstSubfolderSpec = 16;', 'dstSubfolderSpec = 13;')
p.write_text(s)
PY
fi
echo "Project ready: WristControl.xcodeproj"
